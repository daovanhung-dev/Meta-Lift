"""View điều phối API AD41."""

from typing import Annotated, Literal
from uuid import UUID

from fastapi import Depends, Query, Request
from fastapi.responses import JSONResponse
from sqlalchemy.orm import Session

from app.core.config import Settings
from app.core.database import get_db
from app.core.responses import ApiResponse, ErrorDetail, error_response
from app.core.security.authorization import AuthenticatedPrincipal
from app.modules.admin.api_ad41_list_visit_schedules import query
from app.modules.admin.shared import OffsetDateTime, _list_response, get_global_admin


# Liệt kê lịch khảo sát và tính quá hạn theo lịch active chưa có lượt đến.
def list_visit_schedules(
    request: Request,
    principal: Annotated[AuthenticatedPrincipal, Depends(get_global_admin)],
    db: Annotated[Session, Depends(get_db)],
    project_id: Annotated[UUID | None, Query(alias="projectId")] = None,
    site_id: Annotated[UUID | None, Query(alias="siteId")] = None,
    technician_id: Annotated[UUID | None, Query(alias="technicianId")] = None,
    status: Literal["SCHEDULED", "CANCELLED", "SUPERSEDED"] | None = None,
    purpose: Literal["INITIAL_SURVEY", "PIT", "CONSTRUCTION_CHECK"] | None = None,
    is_overdue: Annotated[bool | None, Query(alias="isOverdue")] = None,
    from_at: Annotated[OffsetDateTime | None, Query(alias="from")] = None,
    to_at: Annotated[OffsetDateTime | None, Query(alias="to")] = None,
    page: Annotated[int, Query(ge=1)] = 1,
    page_size: Annotated[int, Query(alias="pageSize", ge=1, le=100)] = 20,
) -> ApiResponse | JSONResponse:
    settings: Settings = request.app.state.settings
    if from_at is not None and to_at is not None and from_at >= to_at:
        return error_response(
            status_code=422,
            business_code=settings.constants.invalid_field,
            message="Khoảng thời gian cần thỏa mãn from < to.",
            errors=[
                ErrorDetail(
                    field="to",
                    code=settings.constants.invalid_field,
                    message="to phải lớn hơn from.",
                )
            ],
            settings=settings,
        )
    params: dict[str, object] = {
        "project_id": project_id,
        "site_id": site_id,
        "technician_id": technician_id,
        "status": status,
        "purpose": purpose,
        "is_overdue": is_overdue,
        "from_at": from_at,
        "to_at": to_at,
    }
    return _list_response(
        db,
        rows_sql=query.SQL_ROWS,
        count_sql=query.SQL_COUNT,
        params=params,
        page=page,
        page_size=page_size,
        settings=settings,
    )
