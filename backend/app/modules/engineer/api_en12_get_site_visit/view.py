"""View điều phối API 12 Engineer."""

from typing import Annotated
from uuid import UUID

from fastapi import Depends, Path, Request
from fastapi.responses import JSONResponse
from sqlalchemy.orm import Session

from app.core.config import Settings
from app.core.database import get_db, query_one
from app.core.responses import ApiResponse, error_response, success_response
from app.core.security.authorization import AuthenticatedPrincipal, get_active_technician
from app.modules.engineer.api_en12_get_site_visit import query
from app.modules.engineer.shared import project_read_access


# Trả SiteVisit và các dữ liệu được tạo trong cùng buổi công trình.
def get_site_visit(
    site_visit_id: Annotated[UUID, Path(alias="siteVisitId")],
    request: Request,
    principal: Annotated[AuthenticatedPrincipal, Depends(get_active_technician)],
    db: Annotated[Session, Depends(get_db)],
) -> ApiResponse | JSONResponse:
    settings: Settings = request.app.state.settings
    visit = query_one(db, query.SQL_VISIT, {"site_visit_id": site_visit_id})
    if visit is None:
        return error_response(status_code=404, settings=settings)
    _scope, scope_error = project_read_access(db, visit["projectId"], principal.user_id, settings)
    if scope_error is not None:
        return scope_error
    visit["latestLocationCheck"] = query_one(
        db, query.SQL_LATEST_LOCATION_CHECK, {"site_visit_id": site_visit_id}
    )
    visit["condition"] = query_one(db, query.SQL_CONDITION, {"site_visit_id": site_visit_id})
    visit["constructionReport"] = query_one(db, query.SQL_REPORT, {"site_visit_id": site_visit_id})
    return success_response(data=visit, settings=settings)
