"""View điều phối thao tác đánh dấu notification Customer đã đọc."""

from typing import Annotated
from uuid import UUID

from fastapi import Depends, Header, Path, Request
from fastapi.responses import JSONResponse
from sqlalchemy.orm import Session

from app.core.database import get_db, query_one
from app.core.responses import ApiResponse, success_response
from app.core.security.authorization import AuthenticatedPrincipal, get_active_customer
from app.modules.admin.shared import (
    _command_complete,
    _command_start,
    _replayed_response,
    _resource_not_found,
    _validate_idempotency_key,
)
from app.modules.guest.api_gu14_mark_customer_notification_read import query
from app.modules.guest.shared import audit_guest_action


# Đánh dấu notification của caller đã đọc, giữ readAt ổn định khi gọi lại.
def mark_customer_notification_read(
    notification_id: Annotated[UUID, Path(alias="notificationId")],
    request: Request,
    principal: Annotated[AuthenticatedPrincipal, Depends(get_active_customer)],
    db: Annotated[Session, Depends(get_db)],
    idempotency_key: Annotated[str | None, Header(alias="Idempotency-Key")] = None,
) -> ApiResponse | JSONResponse:
    settings = request.app.state.settings
    invalid_key = _validate_idempotency_key(idempotency_key, settings)
    if invalid_key is not None:
        return invalid_key
    operation = "guest.notification_read"
    key = idempotency_key or ""
    started = _command_start(
        db,
        principal.user_id,
        operation,
        key,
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
            query.SQL_LOCK_NOTIFICATION,
            {"notification_id": notification_id, "customer_id": principal.user_id},
        )
        if notification is None:
            db.rollback()
            return _resource_not_found(settings)
        updated = query_one(
            db,
            query.SQL_MARK_READ,
            {"notification_id": notification_id, "customer_id": principal.user_id},
        )
        if updated is None:
            db.rollback()
            return _resource_not_found(settings)
        if notification["readAt"] is None:
            audit_guest_action(
                db,
                actor_id=principal.user_id,
                actor_role="CUSTOMER",
                action="GUEST_NOTIFICATION_READ",
                entity_type="GUEST_NOTIFICATION",
                entity_id=notification_id,
            )
        code = settings.constants.notification_read
        _command_complete(
            db,
            principal.user_id,
            operation,
            key,
            started,
            code,
            updated,
            200,
        )
        db.commit()
        return success_response(
            business_code=code,
            message="Notification đã được đánh dấu đã đọc.",
            data=updated,
            settings=settings,
        )
    except Exception:
        db.rollback()
        raise
