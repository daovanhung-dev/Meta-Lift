"""View điều phối API AD49."""

from datetime import date
from typing import Annotated, Literal
from uuid import UUID

from fastapi import Depends, Query, Request
from fastapi.responses import JSONResponse
from sqlalchemy.orm import Session

from app.core.config import Settings
from app.core.database import get_db
from app.core.responses import ApiResponse, error_response
from app.core.security.authorization import AuthenticatedPrincipal
from app.modules.admin.api_ad49_list_service_schedules import query
from app.modules.admin.shared import _list_response, get_global_admin


# Liệt kê lịch hậu mãi và phân biệt outbox được lên lịch với đã gửi.
def list_service_schedules(
    request: Request,
    principal: Annotated[AuthenticatedPrincipal, Depends(get_global_admin)],
    db: Annotated[Session, Depends(get_db)],
    project_id: Annotated[UUID | None, Query(alias="projectId")] = None,
    site_id: Annotated[UUID | None, Query(alias="siteId")] = None,
    technician_id: Annotated[UUID | None, Query(alias="technicianId")] = None,
    customer_id: Annotated[UUID | None, Query(alias="customerId")] = None,
    service_type: Annotated[
        Literal["MAINTENANCE", "WARRANTY"] | None, Query(alias="serviceType")
    ] = None,
    status: Literal["SCHEDULED", "COMPLETED", "CANCELLED"] | None = None,
    is_overdue: Annotated[bool | None, Query(alias="isOverdue")] = None,
    from_date: Annotated[date | None, Query(alias="from")] = None,
    to_date: Annotated[date | None, Query(alias="to")] = None,
    page: Annotated[int, Query(ge=1)] = 1,
    page_size: Annotated[int, Query(alias="pageSize", ge=1, le=100)] = 20,
) -> ApiResponse | JSONResponse:
    settings: Settings = request.app.state.settings
    if from_date is not None and to_date is not None and from_date >= to_date:
        return error_response(
            status_code=422,
            business_code=settings.constants.invalid_field,
            message="Khoảng ngày cần thỏa mãn from < to.",
            settings=settings,
        )
    return _list_response(
        db,
        rows_sql=query.SQL_ROWS,
        count_sql=query.SQL_COUNT,
        params={
            "project_id": project_id,
            "site_id": site_id,
            "technician_id": technician_id,
            "customer_id": customer_id,
            "service_kind": service_type,
            "status": status,
            "is_overdue": is_overdue,
            "from_date": from_date,
            "to_date": to_date,
            "business_timezone": settings.constants.business_timezone,
        },
        page=page,
        page_size=page_size,
        settings=settings,
    )
