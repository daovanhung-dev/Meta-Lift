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
    site_id: Annotated[UUID | None, Query(alias="siteId")] = None,
    is_overdue: Annotated[bool | None, Query(alias="isOverdue")] = None,
    page: Annotated[int, Query(ge=1)] = 1,
    page_size: Annotated[int, Query(alias="pageSize", ge=1, le=100)] = 20,
) -> ApiResponse:
    settings: Settings = request.app.state.settings
    params: dict[str, object] = {
        "q": f"%{q.strip()}%" if q and q.strip() else None,
        "stage": stage,
        "sale_id": sale_id,
        "technician_id": technician_id,
        "site_id": site_id,
        "is_overdue": is_overdue,
    }
    where = """(CAST(:q AS TEXT) IS NULL OR p.owner_full_name ILIKE :q OR p.owner_address ILIKE :q
            OR sale.display_name ILIKE :q)
        AND (CAST(:stage AS TEXT) IS NULL OR p.stage = :stage)
        AND (CAST(:sale_id AS UUID) IS NULL OR p.sale_id = :sale_id)
        AND (CAST(:technician_id AS UUID) IS NULL OR active.technician_id = :technician_id)
        AND (CAST(:site_id AS UUID) IS NULL OR EXISTS (
            SELECT 1 FROM metalift.sites filter_site
            WHERE filter_site.project_id = p.id AND filter_site.id = :site_id))
        AND (CAST(:is_overdue AS BOOLEAN) IS NULL OR
            (EXISTS (SELECT 1 FROM metalift.visit_schedules overdue_schedule
                     WHERE overdue_schedule.project_id = p.id
                       AND overdue_schedule.status = 'SCHEDULED'
                       AND overdue_schedule.scheduled_at < clock_timestamp()
                       AND NOT EXISTS (SELECT 1 FROM metalift.site_visits overdue_visit
                                       WHERE overdue_visit.schedule_id = overdue_schedule.id)))
             = :is_overdue)"""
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
