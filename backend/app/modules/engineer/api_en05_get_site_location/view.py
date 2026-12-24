"""View điều phối API 05 Engineer."""

from typing import Annotated
from uuid import UUID

from fastapi import Depends, Path, Request
from fastapi.responses import JSONResponse
from sqlalchemy.orm import Session

from app.core.config import Settings
from app.core.database import get_db, query_one
from app.core.responses import ApiResponse, error_response, success_response
from app.core.security.authorization import AuthenticatedPrincipal, get_active_technician
from app.modules.engineer.api_en05_get_site_location import query
from app.modules.engineer.shared import project_read_access


# Lấy địa chỉ và tọa độ của Site thuộc Project được giao hiện tại hoặc trước đây.
def get_site_location(
    project_id: Annotated[UUID, Path(alias="projectId")],
    site_id: Annotated[UUID, Path(alias="siteId")],
    request: Request,
    principal: Annotated[AuthenticatedPrincipal, Depends(get_active_technician)],
    db: Annotated[Session, Depends(get_db)],
) -> ApiResponse | JSONResponse:
    settings: Settings = request.app.state.settings
    _scope, scope_error = project_read_access(db, project_id, principal.user_id, settings)
    if scope_error is not None:
        return scope_error
    location = query_one(
        db, query.SQL_SITE_LOCATION, {"project_id": project_id, "site_id": site_id}
    )
    if location is None:
        return error_response(status_code=404, settings=settings)
    return success_response(data=location, settings=settings)
