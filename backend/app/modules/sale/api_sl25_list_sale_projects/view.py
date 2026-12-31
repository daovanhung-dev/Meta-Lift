"""Điều phối API nghiệp vụ Sale."""

from typing import Annotated, Literal

from fastapi import Depends, Query, Request
from sqlalchemy.orm import Session

from app.core.database import get_db
from app.core.responses import ApiResponse, success_response
from app.modules.sale.api_sl25_list_sale_projects import query
from app.modules.sale.shared import _list_response
from app.utils.authorization import AuthenticatedPrincipal, get_active_sale


# Liệt kê Project của Sale với assignment, lịch tới và trạng thái hỗ trợ bàn giao.
def list_sale_projects(
    request: Request,
    principal: Annotated[AuthenticatedPrincipal, Depends(get_active_sale)],
    db: Annotated[Session, Depends(get_db)],
    stage: (
        Literal["HANDOVER", "INITIAL_SURVEY", "CONSTRUCTION_TO_OH", "INSTALLATION", "COMPLETED"]
        | None
    ) = None,
    q: str | None = None,
    handover_status: Annotated[
        Literal["OPEN", "COMPLETED"] | None, Query(alias="handoverStatus")
    ] = None,
    page: Annotated[int, Query(ge=1)] = 1,
    page_size: Annotated[int, Query(alias="pageSize", ge=1, le=100)] = 20,
) -> ApiResponse:
    settings = request.app.state.settings
    source = query.SQL_01
    rows_source = query.SQL_02
    rows, meta = _list_response(
        db,
        rows_sql=query.SQL_03 + rows_source + query.SQL_04,
        count_sql=query.SQL_05 + source,
        params={
            "sale_id": principal.user_id,
            "stage": stage,
            "handover_status": handover_status,
            "q": f"%{q.strip()}%" if q and q.strip() else None,
        },
        page=page,
        page_size=page_size,
    )
    return success_response(data=rows, meta=meta, settings=settings)
