"""View điều phối API 08 Admin."""

from typing import Annotated, Literal
from uuid import UUID

from fastapi import Depends, Query, Request
from sqlalchemy.orm import Session

from app.core.config import Settings
from app.core.database import get_db
from app.core.responses import ApiResponse
from app.core.security.authorization import AuthenticatedPrincipal
from app.modules.admin.api_ad08_list_projects import query
from app.modules.admin.shared import (
    _list_response,
    get_global_admin,
)


# Trả hàng đợi dự án cùng Sale, phân công hiện tại và lịch kế tiếp.
def list_projects(
    request: Request,
    principal: Annotated[AuthenticatedPrincipal, Depends(get_global_admin)],
    db: Annotated[Session, Depends(get_db)],
    q: str | None = None,
    stage: Literal["HANDOVER", "INITIAL_SURVEY", "CONSTRUCTION_TO_OH", "INSTALLATION", "COMPLETED"]
    | None = None,
    sale_id: Annotated[UUID | None, Query(alias="saleId")] = None,
    technician_id: Annotated[UUID | None, Query(alias="technicianId")] = None,
    page: Annotated[int, Query(ge=1)] = 1,
    page_size: Annotated[int, Query(alias="pageSize", ge=1, le=100)] = 20,
) -> ApiResponse:
    settings: Settings = request.app.state.settings
    params: dict[str, object] = {
        "q": f"%{q.strip()}%" if q and q.strip() else None,
        "stage": stage,
        "sale_id": sale_id,
        "technician_id": technician_id,
    }
    where = """(CAST(:q AS TEXT) IS NULL OR p.owner_full_name ILIKE :q OR p.owner_address ILIKE :q
            OR sale.display_name ILIKE :q)
        AND (CAST(:stage AS TEXT) IS NULL OR p.stage = :stage)
        AND (CAST(:sale_id AS UUID) IS NULL OR p.sale_id = :sale_id)
        AND (CAST(:technician_id AS UUID) IS NULL OR active.technician_id = :technician_id)"""
    source = query.SQL_001.format(_arg0=where)
    rows_sql = query.SQL_002.format(_arg0=source)
    return _list_response(
        db,
        rows_sql=rows_sql,
        count_sql=query.SQL_003.format(_arg0=source),
        params=params,
        page=page,
        page_size=page_size,
        settings=settings,
    )
