"""View điều phối API 26 Engineer."""

from typing import Annotated
from uuid import UUID

from fastapi import Depends, Header, Path, Request
from fastapi.responses import JSONResponse
from sqlalchemy.orm import Session

from app.core.config import Settings
from app.core.database import execute_query, get_db, query_one
from app.core.responses import ApiResponse, error_response, success_response
from app.core.security.authorization import AuthenticatedPrincipal, get_active_technician
from app.modules.admin.shared import (
    _command_complete,
    _command_start,
    _replayed_response,
    _validate_idempotency_key,
)
from app.modules.engineer.api_en26_mark_engineer_notification_read import query


# Đánh dấu readAt một lần và lưu kết quả command để hỗ trợ retry an toàn.
def mark_engineer_notification_read(
    notification_id: Annotated[UUID, Path(alias="notificationId")],
    request: Request,
    principal: Annotated[AuthenticatedPrincipal, Depends(get_active_technician)],
    db: Annotated[Session, Depends(get_db)],
    idempotency_key: Annotated[str | None, Header(alias="Idempotency-Key")] = None,
) -> ApiResponse | JSONResponse:
    settings: Settings = request.app.state.settings
    key_error = _validate_idempotency_key(idempotency_key, settings)
    if key_error:
        return key_error
    operation = "engineer.notification_read"
    started = _command_start(
        db,
        principal.user_id,
        operation,
        idempotency_key or "",
        {"notificationId": str(notification_id)},
        settings,
    )
    if isinstance(started, JSONResponse):
        db.rollback()
        return started
    if started is not None:
        db.rollback()
        return _replayed_response(started, settings)
    try:
        notification = query_one(
            db,
            query.SQL_LOCK,
            {"notification_id": notification_id, "technician_id": principal.user_id},
        )
        if notification is None:
            db.rollback()
            return error_response(status_code=404, settings=settings)
        updated = query_one(
            db,
            query.SQL_MARK_READ,
            {"notification_id": notification_id, "technician_id": principal.user_id},
        )
        if updated is None:
            raise RuntimeError("Không cập nhật được notification.")
        if notification["read_at"] is None:
            execute_query(
                db,
                query.SQL_AUDIT,
                {"actor_id": principal.user_id, "notification_id": notification_id},
            )
        _command_complete(
            db,
            principal.user_id,
            operation,
            idempotency_key or "",
            started,
            settings.constants.notification_read,
            updated,
            200,
        )
        db.commit()
        return success_response(
            business_code=settings.constants.notification_read,
            data=updated,
            settings=settings,
        )
    except Exception:
        db.rollback()
        raise
