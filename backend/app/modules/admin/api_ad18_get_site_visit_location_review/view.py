"""View điều phối API 18 Admin."""

from typing import Annotated
from uuid import UUID

from fastapi import Depends, Path, Request
from fastapi.responses import JSONResponse
from sqlalchemy.orm import Session

from app.core.config import Settings
from app.core.database import get_db, query_many, query_one
from app.core.responses import ApiResponse, success_response
from app.core.security.authorization import AuthenticatedPrincipal
from app.modules.admin.api_ad18_get_site_visit_location_review import query
from app.modules.admin.shared import (
    _resource_not_found,
    get_global_admin,
)


# Đọc dữ liệu lịch, site, GPS và xác nhận Technician của một SiteVisit.
def get_location_review(
    site_visit_id: Annotated[UUID, Path(alias="siteVisitId")],
    request: Request,
    principal: Annotated[AuthenticatedPrincipal, Depends(get_global_admin)],
    db: Annotated[Session, Depends(get_db)],
) -> ApiResponse | JSONResponse:
    settings: Settings = request.app.state.settings
    row = query_one(
        db,
        query.SQL_001,
        {
            "id": site_visit_id,
            "gps_threshold": settings.constants.gps_max_distance_meters,
        },
    )
    if row is None:
        return _resource_not_found(settings)
    row["locationChecks"] = query_many(
        db,
        query.SQL_002,
        {"id": site_visit_id},
    )
    return success_response(data=row, settings=settings)
