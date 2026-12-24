"""View điều phối chi tiết Project thuộc Customer."""

from typing import Annotated
from uuid import UUID

from fastapi import Depends, Path, Request
from fastapi.responses import JSONResponse
from sqlalchemy.orm import Session

from app.core.config import Settings
from app.core.database import get_db, query_one
from app.core.responses import ApiResponse, success_response
from app.core.security.authorization import AuthenticatedPrincipal, get_active_customer
from app.modules.guest.api_gu06_get_customer_project import query
from app.modules.guest.shared import not_found


# Trả chi tiết Project mà không lộ CCCD, tọa độ hoặc dữ liệu nội bộ.
def get_customer_project(
    project_id: Annotated[UUID, Path(alias="projectId")],
    request: Request,
    principal: Annotated[AuthenticatedPrincipal, Depends(get_active_customer)],
    db: Annotated[Session, Depends(get_db)],
) -> ApiResponse | JSONResponse:
    settings: Settings = request.app.state.settings
    project = query_one(
        db,
        query.SQL_DETAIL,
        {"project_id": project_id, "customer_id": principal.user_id},
    )
    if project is None:
        return not_found(settings)
    return success_response(
        message="Lấy chi tiết Project thành công.",
        data=project,
        settings=settings,
    )
