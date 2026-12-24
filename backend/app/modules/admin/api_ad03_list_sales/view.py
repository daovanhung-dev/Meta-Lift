"""View điều phối API 03 Admin."""

from typing import Annotated

from fastapi import Depends, Query, Request
from fastapi.responses import JSONResponse
from sqlalchemy.orm import Session

from app.core.config import Settings
from app.core.database import get_db
from app.core.responses import ApiResponse, ErrorDetail, error_response
from app.core.security.authorization import AuthenticatedPrincipal, get_active_admin
from app.modules.admin.api_ad03_list_sales import query
from app.modules.admin.shared import (
    OffsetDateTime,
    _list_response,
)


# Liệt kê Sale có lead, điểm chăm sóc và phân bố mức tiềm năng.
def list_sales(
    request: Request,
    principal: Annotated[AuthenticatedPrincipal, Depends(get_active_admin)],
    db: Annotated[Session, Depends(get_db)],
    q: str | None = None,
    page: Annotated[int, Query(ge=1)] = 1,
    page_size: Annotated[int, Query(alias="pageSize", ge=1, le=100)] = 20,
    from_at: Annotated[OffsetDateTime | None, Query(alias="from")] = None,
    to_at: Annotated[OffsetDateTime | None, Query(alias="to")] = None,
) -> ApiResponse | JSONResponse:
    settings: Settings = request.app.state.settings
    if from_at is not None and to_at is not None and from_at >= to_at:
        return error_response(
            status_code=422,
            business_code=settings.constants.invalid_field,
            message="Khoảng thời gian cần thỏa mãn from < to.",
            errors=[
                ErrorDetail(
                    field="to",
                    code=settings.constants.invalid_field,
                    message="to phải lớn hơn from.",
                )
            ],
            settings=settings,
        )
    params: dict[str, object] = {
        "q": f"%{q.strip()}%" if q and q.strip() else None,
        "from_at": from_at,
        "to_at": to_at,
    }
    if principal.admin_scope == "SALES_MANAGER":
        params["managed_ids"] = list(principal.managed_sale_ids)
        scope_filter = "a.id = ANY(:managed_ids) AND"
    else:
        scope_filter = ""
    where = f"""a.role = 'SALE' AND a.is_active = TRUE AND {scope_filter}
        (CAST(:q AS TEXT) IS NULL OR a.display_name ILIKE :q OR a.username ILIKE :q)"""
    from_sql = query.SQL_001.format(_arg0=where)
    rows_sql = query.SQL_002.format(_arg0=from_sql)
    result = _list_response(
        db,
        rows_sql=rows_sql,
        count_sql=query.SQL_003.format(_arg0=from_sql),
        params=params,
        page=page,
        page_size=page_size,
        settings=settings,
    )
    result["data"] = [
        {
            **row,
            "uncontactedLeadCount": None,
            "overdueFollowUpCount": None,
            "upcomingFollowUpCount": None,
            "signedContractCount": None,
            "convertedLeadCount": None,
            "conversionRate": None,
            "reportingPeriod": (
                {"from": from_at, "to": to_at} if from_at is not None or to_at is not None else None
            ),
        }
        for row in result["data"]
    ]
    return result
