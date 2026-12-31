"""Điều phối API nghiệp vụ Sale."""

from datetime import datetime
from typing import Annotated, Literal

from fastapi import Depends, Query, Request
from fastapi.responses import JSONResponse
from sqlalchemy.orm import Session

from app.core.database import get_db
from app.core.responses import ApiResponse, success_response
from app.modules.sale.api_sl03_list_sale_leads import query
from app.modules.sale.read_views import _range_error, _valid_range
from app.modules.sale.shared import _list_response
from app.utils.authorization import AuthenticatedPrincipal, get_active_sale


# Liệt kê lead thuộc Sale theo tiềm năng, hoạt động và chuỗi tìm kiếm.
def list_sale_leads(
    request: Request,
    principal: Annotated[AuthenticatedPrincipal, Depends(get_active_sale)],
    db: Annotated[Session, Depends(get_db)],
    q: str | None = None,
    potential: Literal["HOT", "WARM", "COOL", "COLD", "UNKNOWN", "NOT_INTERESTED"] | None = None,
    last_activity_from: Annotated[datetime | None, Query(alias="lastActivityFrom")] = None,
    last_activity_to: Annotated[datetime | None, Query(alias="lastActivityTo")] = None,
    page: Annotated[int, Query(ge=1)] = 1,
    page_size: Annotated[int, Query(alias="pageSize", ge=1, le=100)] = 20,
) -> ApiResponse | JSONResponse:
    settings = request.app.state.settings
    if not _valid_range(last_activity_from, last_activity_to):
        return _range_error(settings)
    params: dict[str, object] = {
        "sale_id": principal.user_id,
        "q": f"%{q.strip()}%" if q and q.strip() else None,
        "potential": potential,
        "from_at": last_activity_from,
        "to_at": last_activity_to,
    }
    source = query.SQL_01
    rows_sql = query.SQL_02 + source + query.SQL_03
    rows_sql += "l.id DESC LIMIT :limit OFFSET :offset"
    rows, meta = _list_response(
        db,
        rows_sql=rows_sql,
        count_sql=query.SQL_04 + source,
        params=params,
        page=page,
        page_size=page_size,
    )
    return success_response(data=rows, meta=meta, settings=settings)
