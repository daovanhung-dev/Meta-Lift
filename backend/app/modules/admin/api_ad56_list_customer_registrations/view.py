"""View điều phối API Admin liệt kê yêu cầu tự đăng ký khách hàng."""

from typing import Annotated, Literal

from fastapi import Depends, Query, Request
from sqlalchemy.orm import Session

from app.core.database import get_db
from app.core.responses import ApiResponse
from app.modules.admin.api_ad56_list_customer_registrations import query
from app.modules.admin.shared import _list_response, get_global_admin
from app.utils.authorization import AuthenticatedPrincipal


# Trả danh sách yêu cầu tự đăng ký của khách hàng theo trạng thái và từ khóa tìm kiếm.
def list_customer_registrations(
    request: Request,
    principal: Annotated[AuthenticatedPrincipal, Depends(get_global_admin)],
    db: Annotated[Session, Depends(get_db)],
    status: Literal["PENDING", "APPROVED", "REJECTED"] | None = None,
    q: str | None = None,
    page: Annotated[int, Query(ge=1)] = 1,
    page_size: Annotated[int, Query(alias="pageSize", ge=1, le=100)] = 20,
) -> ApiResponse:
    _ = principal
    params: dict[str, object] = {
        "status": status,
        "q": f"%{q.strip()}%" if q and q.strip() else None,
    }
    return _list_response(
        db,
        rows_sql=query.SQL_ROWS,
        count_sql=query.SQL_COUNT,
        params=params,
        page=page,
        page_size=page_size,
        settings=request.app.state.settings,
    )
