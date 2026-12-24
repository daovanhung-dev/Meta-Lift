"""View điều phối API AD51."""

from typing import Annotated, Literal
from uuid import UUID

from fastapi import Depends, Path, Query, Request
from fastapi.responses import JSONResponse
from sqlalchemy.orm import Session

from app.core.config import Settings
from app.core.database import get_db, query_one
from app.core.responses import ApiResponse, error_response
from app.core.security.authorization import AuthenticatedPrincipal
from app.modules.admin.api_ad51_list_project_service_history import query
from app.modules.admin.shared import (
    OffsetDateTime,
    _list_response,
    _resource_not_found,
    get_global_admin,
)


# Liệt kê lịch sử hậu mãi đã kết thúc sau khi xác minh Project/Site.
def list_project_service_history(
    project_id: Annotated[UUID, Path(alias="projectId")],
    request: Request,
    principal: Annotated[AuthenticatedPrincipal, Depends(get_global_admin)],
    db: Annotated[Session, Depends(get_db)],
    site_id: Annotated[UUID | None, Query(alias="siteId")] = None,
    technician_id: Annotated[UUID | None, Query(alias="technicianId")] = None,
    service_type: Annotated[
        Literal["MAINTENANCE", "WARRANTY"] | None, Query(alias="serviceType")
    ] = None,
    status: Literal["COMPLETED", "CANCELLED"] | None = None,
    from_at: Annotated[OffsetDateTime | None, Query(alias="from")] = None,
    to_at: Annotated[OffsetDateTime | None, Query(alias="to")] = None,
    page: Annotated[int, Query(ge=1)] = 1,
    page_size: Annotated[int, Query(alias="pageSize", ge=1, le=100)] = 20,
) -> ApiResponse | JSONResponse:
    settings: Settings = request.app.state.settings
    if query_one(db, query.SQL_PROJECT_EXISTS, {"project_id": project_id}) is None:
        return _resource_not_found(settings)
    if (
        site_id is not None
        and query_one(db, query.SQL_SITE_BELONGS, {"project_id": project_id, "site_id": site_id})
        is None
    ):
        return _resource_not_found(settings)
    if from_at is not None and to_at is not None and from_at >= to_at:
        return error_response(
            status_code=422,
            business_code=settings.constants.invalid_field,
            message="Khoảng thời gian cần thỏa mãn from < to.",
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
            "service_kind": service_type,
            "status": status,
            "from_at": from_at,
            "to_at": to_at,
        },
        page=page,
        page_size=page_size,
        settings=settings,
    )
