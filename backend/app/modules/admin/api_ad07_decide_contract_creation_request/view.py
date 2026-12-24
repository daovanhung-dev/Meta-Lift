"""View điều phối API 07 Admin."""

from typing import Annotated
from uuid import UUID

from fastapi import Depends, Header, Path, Request
from fastapi.responses import JSONResponse
from sqlalchemy.orm import Session

from app.core.config import Settings
from app.core.database import execute_query, get_db, query_one
from app.core.responses import ApiResponse, error_response, success_response
from app.core.security.authorization import AuthenticatedPrincipal
from app.modules.admin.api_ad07_decide_contract_creation_request import query
from app.modules.admin.api_ad07_decide_contract_creation_request.models import (
    ContractDecisionRequest,
)
from app.modules.admin.shared import (
    _audit,
    _command_complete,
    _command_start,
    _contract_detail,
    _replayed_response,
    _resource_not_found,
    _validate_idempotency_key,
    get_global_admin,
)


# Ghi quyết định hợp đồng một lần cùng audit và kết quả idempotency.
def decide_contract_request(
    request_id: Annotated[UUID, Path(alias="requestId")],
    payload: ContractDecisionRequest,
    request: Request,
    principal: Annotated[AuthenticatedPrincipal, Depends(get_global_admin)],
    db: Annotated[Session, Depends(get_db)],
    idempotency_key: Annotated[str | None, Header(alias="Idempotency-Key")] = None,
) -> ApiResponse | JSONResponse:
    settings: Settings = request.app.state.settings
    return _decide_contract_command(request_id, payload, db, principal, idempotency_key, settings)


# Áp dụng trạng thái hợp đồng, audit và idempotency atomically.
def _decide_contract_command(
    request_id: UUID,
    payload: ContractDecisionRequest,
    db: Session,
    principal: AuthenticatedPrincipal,
    idempotency_key: str | None,
    settings: Settings,
) -> ApiResponse | JSONResponse:
    if payload.decision != "APPROVE" and not (payload.reason or "").strip():
        return error_response(
            status_code=422,
            business_code=settings.constants.contract_reason_error,
            message="Từ chối hoặc yêu cầu bổ sung cần reason không rỗng.",
            settings=settings,
        )
    key_error = _validate_idempotency_key(idempotency_key, settings)
    if key_error:
        return key_error
    operation = "admin.contract_decision"
    started = _command_start(
        db,
        principal.user_id,
        operation,
        idempotency_key or "",
        payload.model_dump(mode="json") | {"requestId": str(request_id)},
        settings,
    )
    if isinstance(started, JSONResponse):
        db.rollback()
        return started
    if started is not None:
        db.rollback()
        return _replayed_response(started, settings)
    try:
        record = query_one(
            db,
            query.SQL_001,
            {"id": request_id},
        )
        if record is None:
            db.rollback()
            return _resource_not_found(settings)
        if record["status"] != "PENDING":
            db.rollback()
            return error_response(
                status_code=409,
                business_code=settings.constants.contract_pending_error,
                message="Yêu cầu hợp đồng không còn chờ quyết định.",
                settings=settings,
            )
        status_map = {
            "APPROVE": ("APPROVED", settings.constants.contract_approved, True),
            "REJECT": ("REJECTED", settings.constants.contract_rejected, False),
            "REQUEST_CHANGES": (
                "NEEDS_INFO",
                settings.constants.contract_changes_requested,
                False,
            ),
        }
        status, code, signing_allowed = status_map[payload.decision]
        reason = payload.reason.strip() if payload.reason else None
        execute_query(
            db,
            query.SQL_002,
            {
                "status": status,
                "decision": payload.decision,
                "reason": reason,
                "actor_id": principal.user_id,
                "request_id": request_id,
            },
        )
        notification_text = {
            "APPROVED": "Admin đã duyệt yêu cầu tạo hợp đồng.",
            "REJECTED": "Admin đã từ chối yêu cầu tạo hợp đồng.",
            "NEEDS_INFO": "Admin yêu cầu bổ sung thông tin hồ sơ hợp đồng.",
        }[status]
        execute_query(
            db,
            """INSERT INTO metalift.sale_notifications
               (recipient_sale_id, kind, message, reference_type, reference_id)
               VALUES (:sale_id, 'CONTRACT_REQUEST_DECISION', :message,
                       'CONTRACT_REQUEST', :request_id)
               ON CONFLICT DO NOTHING""",
            {
                "sale_id": record["sale_id"],
                "message": notification_text,
                "request_id": request_id,
            },
        )
        _audit(
            db,
            actor_id=principal.user_id,
            action=f"CONTRACT_{payload.decision}",
            entity_type="CONTRACT_CREATION_REQUEST",
            entity_id=request_id,
            reason=reason,
        )
        detail = _contract_detail(db, request_id)
        result = {"request": detail, "signingAllowed": signing_allowed}
        _command_complete(
            db,
            principal.user_id,
            operation,
            idempotency_key or "",
            started,
            code,
            result,
            200,
        )
        db.commit()
        return success_response(business_code=code, data=result, settings=settings)
    except Exception:
        db.rollback()
        raise
