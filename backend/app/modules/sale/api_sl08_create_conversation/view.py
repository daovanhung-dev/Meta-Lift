import hashlib
import json
from typing import Annotated
from uuid import UUID, uuid4

from fastapi import Depends, Header, Path, Request
from fastapi.responses import JSONResponse
from sqlalchemy.exc import IntegrityError
from sqlalchemy.orm import Session

from app.core.database import execute_query, get_db, query_one
from app.core.responses import ApiResponse, error_response, success_response
from app.core.security.authorization import AuthenticatedPrincipal, get_active_sale
from app.modules.admin.shared import _command_complete
from app.modules.sale.shared import (
    CreateConversationRequest,
    _audit_sale,
    _begin_command,
)


# Lưu hội thoại cùng operation và outbox để worker có thể tiếp nhận sau này.
def create_conversation(
    lead_id: Annotated[UUID, Path(alias="leadId")],
    payload: CreateConversationRequest,
    request: Request,
    principal: Annotated[AuthenticatedPrincipal, Depends(get_active_sale)],
    db: Annotated[Session, Depends(get_db)],
    idempotency_key: Annotated[str | None, Header(alias="Idempotency-Key")] = None,
) -> ApiResponse | JSONResponse:
    settings = request.app.state.settings
    key, replay = _begin_command(
        db,
        settings,
        principal.user_id,
        "sale.create_conversation",
        idempotency_key,
        payload.model_dump(mode="json") | {"leadId": str(lead_id)},
    )
    if replay is not None:
        return replay
    if payload.content_text is None and payload.audio_ref is None:
        db.rollback()
        return error_response(
            status_code=422,
            business_code=settings.constants.sale_care_evidence_missing,
            message="Cần nội dung chữ hoặc audioRef hợp lệ.",
            settings=settings,
        )
    if payload.audio_ref is not None and (
        payload.channel != "IN_APP_CALL"
        or not payload.consent_captured
        or payload.consented_at is None
        or payload.consented_at > payload.occurred_at
    ):
        db.rollback()
        return error_response(
            status_code=422,
            business_code=settings.constants.sale_contact_consent_invalid,
            message="Ghi âm cần cuộc gọi trong app và consent hợp lệ.",
            settings=settings,
        )
    try:
        lead = query_one(
            db,
            "SELECT id FROM metalift.leads WHERE id = :lead_id AND sale_id = :sale_id FOR UPDATE",
            {"lead_id": lead_id, "sale_id": principal.user_id},
        )
        if lead is None:
            db.rollback()
            return error_response(status_code=404, settings=settings)
        if payload.audio_ref is not None:
            audio = query_one(
                db,
                """SELECT media_ref FROM metalift.media_assets
                   WHERE media_ref = :media_ref AND owner_user_id = :sale_id
                     AND parent_type = 'LEAD' AND parent_id = :lead_id
                     AND content_type LIKE 'audio/%'""",
                {
                    "media_ref": payload.audio_ref,
                    "sale_id": principal.user_id,
                    "lead_id": lead_id,
                },
            )
            if audio is None:
                db.rollback()
                return error_response(
                    status_code=422,
                    business_code=settings.constants.invalid_field,
                    message="audioRef phải là media cuộc gọi đã cấp cho Lead này.",
                    settings=settings,
                )
        communication = query_one(
            db,
            """INSERT INTO metalift.lead_communications
               (lead_id, sale_id, sender_user_id, kind, channel, direction, occurred_at,
                content_text, recording_ref, recording_status, analysis_status)
               VALUES (:lead_id, :sale_id, :sale_id, :kind, :channel, 'OUTBOUND',
                       :occurred_at, :content_text, :audio_ref,
                       :recording_status,
                       'QUEUED')
               RETURNING id AS "conversationId", lead_id AS "leadId", sale_id AS "saleId",
                         kind, channel, occurred_at AS "occurredAt",
                         left(content_text, 240) AS "contentPreview",
                         content_ref AS "contentRef", recording_ref AS "audioRef",
                         analysis_status AS "analysisStatus", created_at AS "createdAt\"""",
            {
                "lead_id": lead_id,
                "sale_id": principal.user_id,
                "kind": payload.kind,
                "channel": payload.channel,
                "occurred_at": payload.occurred_at,
                "content_text": payload.content_text,
                "audio_ref": payload.audio_ref,
                "recording_status": "AVAILABLE"
                if payload.audio_ref is not None
                else "NOT_PROVIDED",
            },
        )
        if communication is None or key is None:
            raise RuntimeError("Không lưu được giao tiếp.")
        if payload.content_text is not None:
            content_ref = str(uuid4())
            content_bytes = payload.content_text.encode("utf-8")
            execute_query(
                db,
                """INSERT INTO metalift.media_assets
                   (media_ref, parent_type, parent_id, owner_user_id, content_type,
                    size_bytes, sha256, storage_key, inline_content, created_by)
                   VALUES (:media_ref, 'LEAD_COMMUNICATION', :parent_id, :owner_id,
                           'text/plain; charset=utf-8', :size_bytes, :sha256, NULL,
                           :inline_content, :owner_id)""",
                {
                    "media_ref": content_ref,
                    "parent_id": communication["conversationId"],
                    "owner_id": principal.user_id,
                    "size_bytes": len(content_bytes),
                    "sha256": hashlib.sha256(content_bytes).hexdigest(),
                    "inline_content": payload.content_text,
                },
            )
            execute_query(
                db,
                "UPDATE metalift.lead_communications SET content_ref = :content_ref WHERE id = :id",
                {"content_ref": content_ref, "id": communication["conversationId"]},
            )
            communication["contentRef"] = content_ref
        operation = query_one(
            db,
            """INSERT INTO metalift.sale_analysis_operations (communication_id)
               VALUES (:communication_id)
               RETURNING id AS \"operationId\", created_at AS \"createdAt\"""",
            {"communication_id": communication["conversationId"]},
        )
        if operation is None:
            raise RuntimeError("Không tạo được operation phân tích.")
        execute_query(
            db,
            """INSERT INTO metalift.sale_analysis_outbox (operation_id, payload)
               VALUES (:operation_id, CAST(:payload AS JSONB))""",
            {
                "operation_id": operation["operationId"],
                "payload": json.dumps(
                    {
                        "operationId": str(operation["operationId"]),
                        "conversationId": str(communication["conversationId"]),
                        "leadId": str(lead_id),
                        "saleId": str(principal.user_id),
                    }
                ),
            },
        )
        _audit_sale(
            db,
            principal.user_id,
            "LEAD_COMMUNICATION_RECORDED",
            "LEAD_COMMUNICATION",
            communication["conversationId"],
        )
        response_data = {
            "conversation": communication,
            "operationId": operation["operationId"],
        }
        _command_complete(
            db,
            principal.user_id,
            "sale.create_conversation",
            key,
            None,
            settings.constants.sale_care_conversation_accepted,
            response_data,
            202,
        )
        db.commit()
        return success_response(
            business_code=settings.constants.sale_care_conversation_accepted,
            message="Đã lưu hội thoại và đưa yêu cầu phân tích vào outbox.",
            data=response_data,
            settings=settings,
        )
    except IntegrityError:
        db.rollback()
        return error_response(
            status_code=409, business_code=settings.constants.resource_conflict, settings=settings
        )
    except Exception:
        db.rollback()
        raise
