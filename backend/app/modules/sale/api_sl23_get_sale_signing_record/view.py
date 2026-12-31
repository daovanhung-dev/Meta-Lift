"""Điều phối API nghiệp vụ Sale."""

from typing import Annotated
from uuid import UUID

from fastapi import Depends, Path, Request
from fastapi.responses import JSONResponse
from sqlalchemy.orm import Session

from app.core.database import get_db, query_many, query_one
from app.core.responses import ApiResponse, success_response
from app.modules.sale.api_sl23_get_sale_signing_record import query
from app.modules.sale.read_views import _not_found
from app.utils.authorization import AuthenticatedPrincipal, get_active_sale


# Tải chi tiết SigningRecord và metadata ảnh minh chứng gắn với record.
def get_sale_signing_record(
    record_id: Annotated[UUID, Path(alias="recordId")],
    request: Request,
    principal: Annotated[AuthenticatedPrincipal, Depends(get_active_sale)],
    db: Annotated[Session, Depends(get_db)],
) -> ApiResponse | JSONResponse:
    settings = request.app.state.settings
    row = query_one(
        db,
        query.SQL_01,
        {"record_id": record_id, "sale_id": principal.user_id},
    )
    if row is None:
        return _not_found(settings)
    row["photos"] = query_many(
        db,
        query.SQL_02,
        {"record_id": record_id},
    )
    return success_response(data=row, settings=settings)
