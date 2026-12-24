"""View điều phối API AD45."""

from typing import Annotated
from uuid import UUID

from fastapi import Depends, Path, Request
from fastapi.responses import JSONResponse
from sqlalchemy.orm import Session

from app.core.config import Settings
from app.core.database import execute_query, get_db, query_one
from app.core.responses import ApiResponse, success_response
from app.core.security.authorization import AuthenticatedPrincipal
from app.modules.admin.api_ad45_get_site_visit import query
from app.modules.admin.shared import _resource_not_found, get_global_admin


# Đọc bằng chứng vị trí sau khi kiểm tra phạm vi project/site và ghi audit.
def get_site_visit(
    site_visit_id: Annotated[UUID, Path(alias="siteVisitId")],
    request: Request,
    principal: Annotated[AuthenticatedPrincipal, Depends(get_global_admin)],
    db: Annotated[Session, Depends(get_db)],
) -> ApiResponse | JSONResponse:
    settings: Settings = request.app.state.settings
    detail = query_one(db, query.SQL_DETAIL, {"site_visit_id": site_visit_id})
    if detail is None:
        return _resource_not_found(settings)
    execute_query(
        db,
        query.SQL_AUDIT_READ,
        {"actor_id": principal.user_id, "entity_id": site_visit_id},
    )
    db.commit()
    return success_response(data=detail, settings=settings)
