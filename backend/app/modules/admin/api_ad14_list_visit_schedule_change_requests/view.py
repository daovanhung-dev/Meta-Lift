"""View điều phối API 14 Admin."""

from typing import Annotated, Literal
from uuid import UUID

from fastapi import Depends, Query, Request
from sqlalchemy.orm import Session

from app.core.config import Settings
from app.core.database import get_db
from app.core.responses import ApiResponse
from app.core.security.authorization import AuthenticatedPrincipal
from app.modules.admin.api_ad14_list_visit_schedule_change_requests import query
from app.modules.admin.shared import (
    OffsetDateTime,
    _list_response,
    get_global_admin,
)


# Liệt kê yêu cầu đổi/hủy lịch theo project, kỹ thuật, trạng thái và thời gian.
def list_schedule_change_requests(
    request: Request,
    principal: Annotated[AuthenticatedPrincipal, Depends(get_global_admin)],
    db: Annotated[Session, Depends(get_db)],
    status: Literal["PENDING", "APPROVED", "REJECTED"] = "PENDING",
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
        "project_id": project_id,
        "technician_id": technician_id,
        "from_at": from_at,
        "to_at": to_at,
    }
    where = """r.status = :status
        AND (CAST(:project_id AS UUID) IS NULL OR r.project_id = :project_id)
        AND (CAST(:technician_id AS UUID) IS NULL OR s.technician_id = :technician_id)
        AND (CAST(:from_at AS TIMESTAMPTZ) IS NULL OR r.requested_at >= :from_at)
        AND (CAST(:to_at AS TIMESTAMPTZ) IS NULL OR r.requested_at <= :to_at)"""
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
