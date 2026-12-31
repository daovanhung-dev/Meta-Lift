"""Điều phối API Sale."""

from typing import Annotated
from uuid import UUID

from fastapi import Depends, Path, Query, Request
from fastapi.responses import JSONResponse
from sqlalchemy.orm import Session

from app.core.database import get_db, query_one
from app.core.responses import ApiResponse, success_response
from app.modules.sale import read_views_query as sql_queries
from app.modules.sale.api_sl36_list_sale_project_visit_schedules import query as api_query
from app.modules.sale.read_views import _not_found
from app.modules.sale.shared import _list_response
from app.utils.authorization import AuthenticatedPrincipal, get_active_sale


# Liệt kê toàn bộ lịch khảo sát công trình thuộc dự án trong phạm vi Sale.
def list_sale_project_visit_schedules(
    project_id: Annotated[UUID, Path(alias="projectId")],
    request: Request,
    principal: Annotated[AuthenticatedPrincipal, Depends(get_active_sale)],
    db: Annotated[Session, Depends(get_db)],
    page: Annotated[int, Query(ge=1)] = 1,
    page_size: Annotated[int, Query(alias="pageSize", ge=1, le=100)] = 50,
) -> ApiResponse | JSONResponse:
    settings = request.app.state.settings
    project = query_one(
        db,
        sql_queries.SQL_LIST_SALE_PROJECT_VISIT_SCHEDULES_1,
        {"project_id": project_id, "sale_id": principal.user_id},
    )
    if project is None:
        return _not_found(settings)
    source = api_query.SQL_01
    rows, meta = _list_response(
        db,
        rows_sql=api_query.SQL_02 + source + api_query.SQL_03,
        count_sql=api_query.SQL_04 + source,
        params={"project_id": project_id},
        page=page,
        page_size=page_size,
    )
    return success_response(data=rows, meta=meta, settings=settings)
