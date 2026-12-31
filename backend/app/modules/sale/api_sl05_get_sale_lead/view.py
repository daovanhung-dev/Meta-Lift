"""Điều phối API nghiệp vụ Sale."""

from typing import Annotated
from uuid import UUID

from fastapi import Depends, Path, Request
from fastapi.responses import JSONResponse
from sqlalchemy.orm import Session

from app.core.database import get_db, query_one
from app.core.responses import ApiResponse, success_response
from app.modules.sale.api_sl05_get_sale_lead import query
from app.modules.sale.read_views import _not_found
from app.modules.sale.shared import _audit_sale_read
from app.utils.authorization import AuthenticatedPrincipal, get_active_sale


# Xem chi tiết Lead cùng latest insight trong phạm vi Sale hiện tại.
def get_sale_lead(
    lead_id: Annotated[UUID, Path(alias="leadId")],
    request: Request,
    principal: Annotated[AuthenticatedPrincipal, Depends(get_active_sale)],
    db: Annotated[Session, Depends(get_db)],
) -> ApiResponse | JSONResponse:
    settings = request.app.state.settings
    row = query_one(
        db,
        query.SQL_01,
        {"lead_id": lead_id, "sale_id": principal.user_id},
    )
    if row is None:
        return _not_found(settings)
    _audit_sale_read(db, principal.user_id, "SALE_LEAD_DETAIL_READ", "LEAD", lead_id)
    db.commit()
    return success_response(data=row, settings=settings)
