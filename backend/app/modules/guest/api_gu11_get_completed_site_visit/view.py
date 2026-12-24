"""View điều phối chi tiết SiteVisit đã công nhận cho Customer."""

from typing import Annotated
from uuid import UUID

from fastapi import Depends, Path, Request
from fastapi.responses import JSONResponse
from sqlalchemy.orm import Session

from app.core.config import Settings
from app.core.database import get_db, query_one
from app.core.responses import ApiResponse, success_response
from app.core.security.authorization import AuthenticatedPrincipal, get_active_customer
from app.modules.guest.api_gu11_get_completed_site_visit import query
from app.modules.guest.shared import not_found


# Chỉ trả thông tin công khai của SiteVisit thuộc Project đã liên kết.
def get_completed_site_visit(
    project_id: Annotated[UUID, Path(alias="projectId")],
    site_visit_id: Annotated[UUID, Path(alias="siteVisitId")],
    request: Request,
    principal: Annotated[AuthenticatedPrincipal, Depends(get_active_customer)],
    db: Annotated[Session, Depends(get_db)],
) -> ApiResponse | JSONResponse:
    settings: Settings = request.app.state.settings
    visit = query_one(
        db,
        query.SQL_DETAIL,
        {
            "project_id": project_id,
            "site_visit_id": site_visit_id,
            "customer_id": principal.user_id,
        },
    )
    if visit is None:
        return not_found(settings)
    return success_response(
        message="Lấy chi tiết SiteVisit thành công.",
        data=visit,
        settings=settings,
    )
