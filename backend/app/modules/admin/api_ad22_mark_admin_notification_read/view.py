"""View điều phối API 22 Admin."""

from typing import Annotated
from uuid import UUID

from fastapi import Depends, Header, Path, Request
from fastapi.responses import JSONResponse
from sqlalchemy.orm import Session

from app.core.config import Settings
from app.core.database import get_db, query_one
from app.core.responses import ApiResponse, success_response
from app.core.security.authorization import AuthenticatedPrincipal
from app.modules.admin.api_ad22_mark_admin_notification_read import query
from app.modules.admin.shared import (
    _audit,
    _command_complete,
    _command_start,
    _replayed_response,
    _resource_not_found,
    _validate_idempotency_key,
    get_global_admin,
)


# Đánh dấu thông báo đã đọc an toàn khi lệnh được gửi lại.
def mark_notification_read(
    notification_id: Annotated[UUID, Path(alias="notificationId")],
    request: Request,
    principal: Annotated[AuthenticatedPrincipal, Depends(get_global_admin)],
    db: Annotated[Session, Depends(get_db)],
    idempotency_key: Annotated[str | None, Header(alias="Idempotency-Key")] = None,
) -> ApiResponse | JSONResponse:
    settings: Settings = request.app.state.settings
    key_error = _validate_idempotency_key(idempotency_key, settings)
    if key_error:
        return key_error
    operation = "admin.notification_read"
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
            query.SQL_001,
            {"id": notification_id, "admin_id": principal.user_id},
        )
        if notification is None:
            db.rollback()
            return _resource_not_found(settings)
        updated = query_one(
            db,
            query.SQL_002,
            {"id": notification_id},
        )
        _audit(
            db,
            actor_id=principal.user_id,
            action="NOTIFICATION_READ",
            entity_type="ADMIN_NOTIFICATION",
            entity_id=notification_id,
        )
        code = settings.constants.notification_read
        _command_complete(
            db,
            principal.user_id,
            operation,
            idempotency_key or "",
            started,
            code,
            updated,
            200,
        )
        db.commit()
        return success_response(business_code=code, data=updated, settings=settings)
    except Exception:
        db.rollback()
        raise
