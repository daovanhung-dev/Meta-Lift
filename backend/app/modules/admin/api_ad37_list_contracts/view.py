"""View điều phối API AD37."""

from datetime import date
from typing import Annotated, Literal
from uuid import UUID

from fastapi import Depends, Query, Request
from fastapi.responses import JSONResponse
from sqlalchemy.orm import Session

from app.core.config import Settings
from app.core.database import get_db
from app.core.responses import ApiResponse, error_response
from app.core.security.authorization import AuthenticatedPrincipal
from app.modules.admin.api_ad37_list_contracts import query
from app.modules.admin.shared import _list_response, get_global_admin


# Liệt kê hợp đồng ký thật, không suy ra từ yêu cầu đã được duyệt.
def list_contracts(
    request: Request,
    principal: Annotated[AuthenticatedPrincipal, Depends(get_global_admin)],
    db: Annotated[Session, Depends(get_db)],
    q: str | None = None,
    sale_id: Annotated[UUID | None, Query(alias="saleId")] = None,
    customer_id: Annotated[UUID | None, Query(alias="customerId")] = None,
    status: Literal["PENDING_SIGNATURE", "SIGNED"] | None = None,
    from_date: Annotated[date | None, Query(alias="from")] = None,
    to_date: Annotated[date | None, Query(alias="to")] = None,
    page: Annotated[int, Query(ge=1)] = 1,
    page_size: Annotated[int, Query(alias="pageSize", ge=1, le=100)] = 20,
) -> ApiResponse | JSONResponse:
    settings: Settings = request.app.state.settings
    if from_date is not None and to_date is not None and from_date >= to_date:
        return error_response(
            status_code=422,
            business_code=settings.constants.invalid_field,
            message="Khoảng ngày cần thỏa mãn from < to.",
            settings=settings,
        )
    return _list_response(
        db,
        rows_sql=query.SQL_ROWS,
        count_sql=query.SQL_COUNT,
        params={
            "q": f"%{q.strip()}%" if q and q.strip() else None,
            "sale_id": sale_id,
            "customer_id": customer_id,
            "status": status,
            "from_at": from_date,
            "to_at": to_date,
        },
        page=page,
        page_size=page_size,
        settings=settings,
    )
