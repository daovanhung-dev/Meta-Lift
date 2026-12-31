"""Điều phối API nghiệp vụ kỹ thuật."""

from typing import Annotated
from uuid import UUID

from fastapi import Depends, Header, Path, Request
from fastapi.responses import JSONResponse
from sqlalchemy.exc import IntegrityError
from sqlalchemy.orm import Session

from app.core.database import execute_query, get_db, query_one
from app.core.responses import ApiResponse, error_response, success_response
from app.modules.admin.shared import (
    _command_complete,
)
from app.modules.engineer.api_en16_create_technical_contact import query
from app.modules.engineer.models import TechnicalContactCreate
from app.modules.engineer.shared_commands import _active_assignment, _audit_engineer, _begin_command
from app.utils.authorization import AuthenticatedPrincipal, get_active_technician


# Lưu lần liên hệ của Kỹ thuật và đóng hỗ trợ bàn giao khi kết nối thành công.
def create_technical_contact(
    project_id: Annotated[UUID, Path(alias="projectId")],
    payload: TechnicalContactCreate,
    request: Request,
    principal: Annotated[AuthenticatedPrincipal, Depends(get_active_technician)],
    db: Annotated[Session, Depends(get_db)],
    idempotency_key: Annotated[str | None, Header(alias="Idempotency-Key")] = None,
) -> ApiResponse | JSONResponse:
    settings = request.app.state.settings
    if payload.audio_ref is not None and (not payload.via_app or payload.channel != "IN_APP_CALL"):
        return error_response(
            status_code=422,
            business_code=settings.constants.sale_contact_consent_invalid,
            message="audioRef chỉ được dùng cho cuộc gọi trong ứng dụng được phép ghi âm.",
            settings=settings,
        )
    key, replay = _begin_command(
        db,
        settings,
        principal.user_id,
        "engineer.create_technical_contact",
        idempotency_key,
        payload.model_dump(mode="json") | {"projectId": str(project_id)},
    )
    if replay is not None:
        return replay
    try:
        project = query_one(
            db,
            query.SQL_01,
            {"project_id": project_id},
        )
        if project is None:
            db.rollback()
            return error_response(status_code=404, settings=settings)
        if _active_assignment(db, project_id, principal.user_id) is None:
            db.rollback()
            return error_response(
                status_code=403,
                business_code=settings.constants.admin_scope_denied,
                settings=settings,
            )
        if payload.audio_ref is not None:
            audio_asset = query_one(
                db,
                query.SQL_02,
                {"media_ref": payload.audio_ref, "project_id": project_id},
            )
            if audio_asset is None:
                db.rollback()
                return error_response(
                    status_code=422,
                    business_code=settings.constants.sale_contact_consent_invalid,
                    message="audioRef phải là audio media đã cấp cho đúng Project.",
                    settings=settings,
                )
        contact = query_one(
            db,
            query.SQL_03,
            {
                "project_id": project_id,
                "customer_id": project["customerId"],
                "technician_id": principal.user_id,
                "channel": payload.channel,
                "via_app": payload.via_app,
                "occurred_at": payload.occurred_at,
                "connected": payload.connected,
                "audio_ref": payload.audio_ref,
            },
        )
        if contact is None or key is None:
            raise RuntimeError("Không lưu được TechnicalContact.")
        if payload.connected:
            execute_query(
                db,
                query.SQL_04,
                {
                    "technician_id": principal.user_id,
                    "contact_id": contact["contactId"],
                    "project_id": project_id,
                },
            )
        _audit_engineer(
            db,
            principal.user_id,
            "TECHNICAL_CONTACT_RECORDED",
            "TECHNICAL_CONTACT",
            contact["contactId"],
        )
        _command_complete(
            db,
            principal.user_id,
            "engineer.create_technical_contact",
            key,
            None,
            settings.constants.contact_created,
            contact,
            201,
        )
        db.commit()
        return success_response(
            business_code=settings.constants.contact_created,
            data=contact,
            settings=settings,
        )
    except IntegrityError:
        db.rollback()
        return error_response(
            status_code=409,
            business_code=settings.constants.resource_conflict,
            settings=settings,
        )
    except Exception:
        db.rollback()
        raise
