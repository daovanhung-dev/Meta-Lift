"""Điều phối API nghiệp vụ Sale."""

from typing import Annotated
from uuid import UUID

from fastapi import Depends, Path, Request
from fastapi.responses import JSONResponse
from sqlalchemy.orm import Session

from app.core.database import get_db, query_many, query_one
from app.core.responses import ApiResponse, success_response
from app.modules.sale.api_sl26_get_sale_project import query
from app.modules.sale.read_views import _not_found
from app.utils.authorization import AuthenticatedPrincipal, get_active_sale


# Xem chi tiết Project, liên kết Customer, Site, lịch và thông tin hỗ trợ bàn giao.
def get_sale_project(
    project_id: Annotated[UUID, Path(alias="projectId")],
    request: Request,
    principal: Annotated[AuthenticatedPrincipal, Depends(get_active_sale)],
    db: Annotated[Session, Depends(get_db)],
) -> ApiResponse | JSONResponse:
    settings = request.app.state.settings
    project = query_one(
        db,
        query.SQL_01,
        {"project_id": project_id, "sale_id": principal.user_id},
    )
    if project is None:
        return _not_found(settings)
    project["customerLinks"] = query_many(
        db,
        query.SQL_02,
        {"project_id": project_id},
    )
    project["sites"] = query_many(
        db,
        query.SQL_03,
        {"project_id": project_id},
    )
    project["handoverSupport"] = query_one(
        db,
        query.SQL_04,
        {"project_id": project_id},
    )
    project["latestTechnicalContact"] = query_one(
        db,
        query.SQL_05,
        {"project_id": project_id},
    )
    project["projectRequests"] = query_many(
        db,
        query.SQL_06,
        {"project_id": project_id},
    )
    return success_response(data=project, settings=settings)
