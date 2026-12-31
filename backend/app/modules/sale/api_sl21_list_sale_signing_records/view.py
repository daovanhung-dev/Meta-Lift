"""Điều phối API nghiệp vụ Sale."""

from datetime import datetime
from typing import Annotated, Literal
from uuid import UUID

from fastapi import Depends, Query, Request
from fastapi.responses import JSONResponse
from sqlalchemy.orm import Session

from app.core.database import get_db
from app.core.responses import ApiResponse, success_response
from app.modules.sale.api_sl21_list_sale_signing_records import query
from app.modules.sale.read_views import _range_error, _valid_range
from app.modules.sale.shared import _list_response
from app.utils.authorization import AuthenticatedPrincipal, get_active_sale


# Liệt kê lịch ký và trạng thái hợp đồng được tạo từ yêu cầu Sale.
def list_sale_signing_records(
    request: Request,
    principal: Annotated[AuthenticatedPrincipal, Depends(get_active_sale)],
    db: Annotated[Session, Depends(get_db)],
    lead_id: Annotated[UUID | None, Query(alias="leadId")] = None,
    status: Literal["SCHEDULED", "CONFIRMED"] | None = None,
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
            "lead_id": lead_id,
            "status": status,
            "from_at": from_at,
            "to_at": to_at,
        },
        page=page,
        page_size=page_size,
    )
    return success_response(data=rows, meta=meta, settings=settings)
