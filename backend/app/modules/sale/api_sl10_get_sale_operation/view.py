"""Điều phối API nghiệp vụ Sale."""

from typing import Annotated
from uuid import UUID

from fastapi import Depends, Path, Request
from fastapi.responses import JSONResponse
from sqlalchemy.orm import Session

from app.core.database import get_db, query_one
from app.core.responses import ApiResponse, success_response
from app.modules.sale.api_sl10_get_sale_operation import query
from app.modules.sale.read_views import _not_found
from app.utils.authorization import AuthenticatedPrincipal, get_active_sale


# Đọc trạng thái operation được tạo từ hội thoại của Sale hiện tại.
def get_sale_operation(
    operation_id: Annotated[UUID, Path(alias="operationId")],
    request: Request,
    principal: Annotated[AuthenticatedPrincipal, Depends(get_active_sale)],
    db: Annotated[Session, Depends(get_db)],
) -> ApiResponse | JSONResponse:
    settings = request.app.state.settings
    row = query_one(
        db,
        query.SQL_01,
        {"operation_id": operation_id, "sale_id": principal.user_id},
    )
    if row is None:
        return _not_found(settings)
    return success_response(data=row, settings=settings)
