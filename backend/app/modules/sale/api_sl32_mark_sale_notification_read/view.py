"""Điều phối API nghiệp vụ Sale."""

from typing import Annotated
from uuid import UUID

from fastapi import Depends, Path, Request
from fastapi.responses import JSONResponse
from sqlalchemy.orm import Session

from app.core.database import get_db, query_one
from app.core.responses import ApiResponse, success_response
from app.modules.sale.api_sl32_mark_sale_notification_read import query
from app.modules.sale.read_views import _not_found
from app.modules.sale.shared import _audit_sale_read
from app.utils.authorization import AuthenticatedPrincipal, get_active_sale


# Đánh dấu notification của Sale đã đọc và cho phép retry an toàn.
def mark_sale_notification_read(
    notification_id: Annotated[UUID, Path(alias="notificationId")],
    request: Request,
    principal: Annotated[AuthenticatedPrincipal, Depends(get_active_sale)],
    db: Annotated[Session, Depends(get_db)],
) -> ApiResponse | JSONResponse:
    settings = request.app.state.settings
    row = query_one(
        db,
        query.SQL_01,
        {"notification_id": notification_id, "sale_id": principal.user_id},
    )
    if row is None:
        db.rollback()
        return _not_found(settings)
    _audit_sale_read(
        db, principal.user_id, "SALE_NOTIFICATION_READ", "SALE_NOTIFICATION", notification_id
    )
    db.commit()
    return success_response(
        business_code=settings.constants.notification_read, data=row, settings=settings
    )
