"""View điều phối thông tin liên hệ Kỹ thuật của Project Customer."""

from typing import Annotated
from uuid import UUID

from fastapi import Depends, Path, Request
from fastapi.responses import JSONResponse
from sqlalchemy.orm import Session

from app.core.config import Settings
from app.core.database import get_db, query_one
from app.core.responses import ApiResponse, error_response, success_response
from app.core.security.authorization import AuthenticatedPrincipal, get_active_customer
from app.modules.guest.api_gu09_get_project_technician import query
from app.modules.guest.shared import has_project_link, not_found


# Chỉ trả số điện thoại khi Customer có Project link và Kỹ thuật ACTIVE.
def get_project_technician(
    project_id: Annotated[UUID, Path(alias="projectId")],
    request: Request,
    principal: Annotated[AuthenticatedPrincipal, Depends(get_active_customer)],
    db: Annotated[Session, Depends(get_db)],
) -> ApiResponse | JSONResponse:
    settings: Settings = request.app.state.settings
    if not has_project_link(db, project_id, principal.user_id):
        return not_found(settings)
    technician = query_one(db, query.SQL_ACTIVE_TECHNICIAN, {"project_id": project_id})
    if technician is None:
        return error_response(
            status_code=409,
            business_code=settings.constants.resource_state_conflict,
            message="Project hiện chưa có Kỹ thuật đang phụ trách.",
            settings=settings,
        )
    if technician["phone"] is None:
        return error_response(
            status_code=409,
            business_code=settings.constants.resource_state_conflict,
            message="Thông tin liên hệ của Kỹ thuật hiện chưa được cấu hình.",
            settings=settings,
        )
    return success_response(
        message="Lấy thông tin Kỹ thuật thành công.",
        data={**technician, "contactChannels": ["PHONE", "IN_APP_CALL"]},
        settings=settings,
    )
