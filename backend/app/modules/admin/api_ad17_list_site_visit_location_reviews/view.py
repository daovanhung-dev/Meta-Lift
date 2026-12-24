"""View điều phối API 17 Admin."""

from typing import Annotated, Literal
from uuid import UUID

from fastapi import Depends, Query, Request
from sqlalchemy.orm import Session

from app.core.config import Settings
from app.core.database import get_db
from app.core.responses import ApiResponse
from app.core.security.authorization import AuthenticatedPrincipal
from app.modules.admin.api_ad17_list_site_visit_location_reviews import query
from app.modules.admin.shared import (
    OffsetDateTime,
    _list_response,
    get_global_admin,
)


# Liệt kê SiteVisit có GPS lệch quá ngưỡng hoặc không có tọa độ.
def list_location_reviews(
    request: Request,
    principal: Annotated[AuthenticatedPrincipal, Depends(get_global_admin)],
    db: Annotated[Session, Depends(get_db)],
    status: Literal["PENDING", "APPROVED", "REJECTED", "OVERRIDDEN"] = "PENDING",
    project_id: Annotated[UUID | None, Query(alias="projectId")] = None,
    technician_id: Annotated[UUID | None, Query(alias="technicianId")] = None,
    from_at: Annotated[OffsetDateTime | None, Query(alias="from")] = None,
    to_at: Annotated[OffsetDateTime | None, Query(alias="to")] = None,
    page: Annotated[int, Query(ge=1)] = 1,
    page_size: Annotated[int, Query(alias="pageSize", ge=1, le=100)] = 20,
) -> ApiResponse:
    settings: Settings = request.app.state.settings
    params: dict[str, object] = {
        "status": status,
        "gps_threshold": settings.constants.gps_max_distance_meters,
        "project_id": project_id,
        "technician_id": technician_id,
        "from_at": from_at,
        "to_at": to_at,
    }
    where = """v.review_status = :status
        AND (v.gps_status = 'MISSING' OR v.distance_meters > :gps_threshold
             OR latest_check.accuracy_meters > :gps_threshold)
        AND (CAST(:project_id AS UUID) IS NULL OR v.project_id = :project_id)
        AND (CAST(:technician_id AS UUID) IS NULL OR v.technician_id = :technician_id)
        AND (CAST(:from_at AS TIMESTAMPTZ) IS NULL OR v.visited_at >= :from_at)
        AND (CAST(:to_at AS TIMESTAMPTZ) IS NULL OR v.visited_at <= :to_at)"""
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
