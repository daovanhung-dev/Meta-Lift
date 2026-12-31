"""Điều phối API Sale."""

from typing import Annotated, Literal
from uuid import UUID

from fastapi import Depends, Path, Query, Request
from fastapi.responses import JSONResponse
from sqlalchemy.orm import Session

from app.core.database import get_db, query_one
from app.core.responses import ApiResponse, error_response, success_response
from app.modules.sale import follow_ups_query as sql_queries
from app.modules.sale.api_sl33_list_sale_lead_follow_ups import query as api_query
from app.modules.sale.shared import _list_response
from app.utils.authorization import AuthenticatedPrincipal, get_active_sale


# Liệt kê các lịch chăm sóc lại của một Lead thuộc phạm vi Sale hiện tại.
def list_sale_lead_follow_ups(
    lead_id: Annotated[UUID, Path(alias="leadId")],
    request: Request,
    principal: Annotated[AuthenticatedPrincipal, Depends(get_active_sale)],
    db: Annotated[Session, Depends(get_db)],
    status: Literal["SCHEDULED", "COMPLETED", "CANCELLED"] | None = None,
    page: Annotated[int, Query(ge=1)] = 1,
    page_size: Annotated[int, Query(alias="pageSize", ge=1, le=100)] = 20,
) -> ApiResponse | JSONResponse:
    settings = request.app.state.settings
    lead = query_one(
        db,
        sql_queries.SQL_LIST_SALE_LEAD_FOLLOW_UPS_1,
        {"lead_id": lead_id, "sale_id": principal.user_id},
    )
    if lead is None:
        return error_response(
            status_code=404,
            business_code=settings.constants.resource_not_found,
            message="Không tìm thấy Lead trong phạm vi Sale.",
            settings=settings,
        )
    source = api_query.SQL_01
    rows_sql = api_query.SQL_02 + source + api_query.SQL_03
    rows, meta = _list_response(
        db,
        rows_sql=rows_sql,
        count_sql=api_query.SQL_04 + source,
        params={"lead_id": lead_id, "sale_id": principal.user_id, "status": status},
        page=page,
        page_size=page_size,
    )
    return success_response(data=rows, meta=meta, settings=settings)
