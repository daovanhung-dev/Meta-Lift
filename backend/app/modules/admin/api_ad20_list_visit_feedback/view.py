"""View điều phối API 20 Admin."""

from typing import Annotated
from uuid import UUID

from fastapi import Depends, Query, Request
from sqlalchemy.orm import Session

from app.core.config import Settings
from app.core.database import get_db
from app.core.responses import ApiResponse
from app.core.security.authorization import AuthenticatedPrincipal
from app.modules.admin.api_ad20_list_visit_feedback import query
from app.modules.admin.shared import (
    OffsetDateTime,
    _list_response,
    get_global_admin,
)


# Liệt kê feedback khách hàng theo rating, project, visit, technician và thời gian.
def list_visit_feedback(
    request: Request,
    principal: Annotated[AuthenticatedPrincipal, Depends(get_global_admin)],
    db: Annotated[Session, Depends(get_db)],
    project_id: Annotated[UUID | None, Query(alias="projectId")] = None,
    site_visit_id: Annotated[UUID | None, Query(alias="siteVisitId")] = None,
    technician_id: Annotated[UUID | None, Query(alias="technicianId")] = None,
    rating: Annotated[int | None, Query(ge=1, le=5)] = None,
    from_at: Annotated[OffsetDateTime | None, Query(alias="from")] = None,
    to_at: Annotated[OffsetDateTime | None, Query(alias="to")] = None,
    page: Annotated[int, Query(ge=1)] = 1,
    page_size: Annotated[int, Query(alias="pageSize", ge=1, le=100)] = 20,
) -> ApiResponse:
    settings: Settings = request.app.state.settings
    params: dict[str, object] = {
        "project_id": project_id,
        "site_visit_id": site_visit_id,
        "technician_id": technician_id,
        "rating": rating,
        "from_at": from_at,
        "to_at": to_at,
    }
    where = """(CAST(:project_id AS UUID) IS NULL OR f.project_id = :project_id)
        AND (CAST(:site_visit_id AS UUID) IS NULL OR f.site_visit_id = :site_visit_id)
        AND (CAST(:technician_id AS UUID) IS NULL OR f.technician_id = :technician_id)
        AND (CAST(:rating AS SMALLINT) IS NULL OR f.rating = :rating)
        AND (CAST(:from_at AS TIMESTAMPTZ) IS NULL OR f.submitted_at >= :from_at)
        AND (CAST(:to_at AS TIMESTAMPTZ) IS NULL OR f.submitted_at <= :to_at)"""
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
