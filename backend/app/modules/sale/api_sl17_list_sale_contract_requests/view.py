"""Điều phối API nghiệp vụ Sale."""

from datetime import datetime
from typing import Annotated, Literal
from uuid import UUID

from fastapi import Depends, Query, Request
from fastapi.responses import JSONResponse
from sqlalchemy.orm import Session

from app.core.database import get_db
from app.core.responses import ApiResponse, success_response
from app.modules.sale.api_sl17_list_sale_contract_requests import query
from app.modules.sale.read_views import _range_error, _valid_range
from app.modules.sale.shared import _list_response
from app.utils.authorization import AuthenticatedPrincipal, get_active_sale


# Liệt kê yêu cầu hợp đồng với mặc định PENDING và CCCD được che.
def list_sale_contract_requests(
    request: Request,
    principal: Annotated[AuthenticatedPrincipal, Depends(get_active_sale)],
    db: Annotated[Session, Depends(get_db)],
    status: Literal["PENDING", "APPROVED", "REJECTED", "NEEDS_INFO"] = "PENDING",
    lead_id: Annotated[UUID | None, Query(alias="leadId")] = None,
    from_at: Annotated[datetime | None, Query(alias="from")] = None,
    to_at: Annotated[datetime | None, Query(alias="to")] = None,
    page: Annotated[int, Query(ge=1)] = 1,
    page_size: Annotated[int, Query(alias="pageSize", ge=1, le=100)] = 20,
) -> ApiResponse | JSONResponse:
    settings = request.app.state.settings
    if not _valid_range(from_at, to_at):
        return _range_error(settings)
    source = query.SQL_01
    rows, meta = _list_response(
        db,
        rows_sql=query.SQL_02 + source + query.SQL_03,
        count_sql=query.SQL_04 + source,
        params={
            "sale_id": principal.user_id,
            "status": status,
            "lead_id": lead_id,
            "from_at": from_at,
            "to_at": to_at,
        },
        page=page,
        page_size=page_size,
    )
    return success_response(data=rows, meta=meta, settings=settings)
