"""View điều phối API AD39."""

from typing import Annotated, Literal
from uuid import UUID

from fastapi import Depends, Query, Request
from sqlalchemy.orm import Session

from app.core.config import Settings
from app.core.database import get_db
from app.core.responses import ApiResponse
from app.core.security.authorization import AuthenticatedPrincipal
from app.modules.admin.api_ad39_list_customers import query
from app.modules.admin.shared import _list_response, get_global_admin


# Liệt kê khách hàng chính thức kể cả khi chưa liên kết tài khoản ứng dụng.
def list_customers(
    request: Request,
    principal: Annotated[AuthenticatedPrincipal, Depends(get_global_admin)],
    db: Annotated[Session, Depends(get_db)],
    q: str | None = None,
    account_status: Annotated[
        Literal["ACTIVE", "INACTIVE", "UNLINKED"] | None, Query(alias="accountStatus")
    ] = None,
    sale_id: Annotated[UUID | None, Query(alias="saleId")] = None,
    page: Annotated[int, Query(ge=1)] = 1,
    page_size: Annotated[int, Query(alias="pageSize", ge=1, le=100)] = 20,
) -> ApiResponse:
    settings: Settings = request.app.state.settings
    return _list_response(
        db,
        rows_sql=query.SQL_ROWS,
        count_sql=query.SQL_COUNT,
        params={
            "q": f"%{q.strip()}%" if q and q.strip() else None,
            "account_status": account_status,
            "sale_id": sale_id,
        },
        page=page,
        page_size=page_size,
        settings=settings,
    )
