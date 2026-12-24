"""View điều phối API AD44."""

from typing import Annotated, Literal
from uuid import UUID

from fastapi import Depends, Path, Query, Request
from fastapi.responses import JSONResponse
from sqlalchemy.orm import Session

from app.core.config import Settings
from app.core.database import get_db, query_one
from app.core.responses import ApiResponse, ErrorDetail, error_response
from app.core.security.authorization import AuthenticatedPrincipal
from app.modules.admin.api_ad44_list_site_visits import query
from app.modules.admin.shared import (
    OffsetDateTime,
    _list_response,
    _resource_not_found,
    get_global_admin,
)


# Liệt kê mọi lượt đến công trình, gồm cả lượt GPS bình thường.
def list_site_visits(
    project_id: Annotated[UUID, Path(alias="projectId")],
    request: Request,
    principal: Annotated[AuthenticatedPrincipal, Depends(get_global_admin)],
    db: Annotated[Session, Depends(get_db)],
    site_id: Annotated[UUID | None, Query(alias="siteId")] = None,
    technician_id: Annotated[UUID | None, Query(alias="technicianId")] = None,
    gps_status: Annotated[
        Literal["WITHIN_RANGE", "OUT_OF_RANGE", "MISSING"] | None, Query(alias="gpsStatus")
    ] = None,
    review_status: Annotated[
        Literal["PENDING", "APPROVED", "REJECTED", "OVERRIDDEN"] | None, Query(alias="reviewStatus")
    ] = None,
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
        and query_one(db, query.SQL_SITE_BELONGS, {"site_id": site_id, "project_id": project_id})
        is None
    ):
        return _resource_not_found(settings)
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
        "gps_status": gps_status,
        "review_status": review_status,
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
