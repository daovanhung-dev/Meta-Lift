"""Điều phối API nghiệp vụ Sale."""

from typing import Annotated
from uuid import UUID

from fastapi import Depends, Path, Request
from fastapi.responses import JSONResponse
from sqlalchemy.orm import Session

from app.core.database import get_db, query_one
from app.core.responses import ApiResponse, success_response
from app.modules.sale.api_sl19_get_sale_contract_request import query
from app.modules.sale.read_views import _not_found
from app.utils.authorization import AuthenticatedPrincipal, get_active_sale


# Đọc chi tiết yêu cầu hợp đồng của Sale và trả CCCD đầy đủ cho chủ hồ sơ.
def get_sale_contract_request(
    request_id: Annotated[UUID, Path(alias="requestId")],
    request: Request,
    principal: Annotated[AuthenticatedPrincipal, Depends(get_active_sale)],
    db: Annotated[Session, Depends(get_db)],
) -> ApiResponse | JSONResponse:
    settings = request.app.state.settings
    row = query_one(
        db,
        query.SQL_01,
        {"request_id": request_id, "sale_id": principal.user_id},
    )
    if row is None:
        return _not_found(settings)
    return success_response(data=row, settings=settings)
