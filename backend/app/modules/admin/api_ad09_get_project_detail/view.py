"""View điều phối API 09 Admin."""

from typing import Annotated
from uuid import UUID

from fastapi import Depends, Path, Request
from fastapi.responses import JSONResponse
from sqlalchemy.orm import Session

from app.core.config import Settings
from app.core.database import get_db, query_many, query_one
from app.core.responses import ApiResponse, success_response
from app.core.security.authorization import AuthenticatedPrincipal
from app.modules.admin.api_ad09_get_project_detail import query
from app.modules.admin.shared import (
    _assignment_resource,
    _resource_not_found,
    get_global_admin,
)


# Tải assignment mới nhất theo project hoặc trả null nếu chưa có.
def _active_assignment(db: Session, project_id: UUID) -> dict[str, object] | None:
    row = query_one(
        db,
        query.SQL_001,
        {"project_id": project_id},
    )
    return _assignment_resource(row)


# Tải schedule sắp tới còn hiệu lực của project.
def _next_schedule(db: Session, project_id: UUID) -> dict[str, object] | None:
    return query_one(
        db,
        query.SQL_002,
        {"project_id": project_id},
    )


# Trả thông tin project, sites, project requests và toàn bộ lịch sử assignment.
def get_project_detail(
    project_id: Annotated[UUID, Path(alias="projectId")],
    request: Request,
    principal: Annotated[AuthenticatedPrincipal, Depends(get_global_admin)],
    db: Annotated[Session, Depends(get_db)],
) -> ApiResponse | JSONResponse:
    settings: Settings = request.app.state.settings
    project = query_one(
        db,
        query.SQL_003,
        {"project_id": project_id},
    )
    if project is None:
        return _resource_not_found(settings)
    project["activeAssignment"] = _active_assignment(db, project_id)
    project["nextVisitSchedule"] = _next_schedule(db, project_id)
    project["sites"] = query_many(
        db,
        query.SQL_004,
        {"project_id": project_id},
    )
    project["projectRequests"] = query_many(
        db,
        query.SQL_005,
        {"project_id": project_id},
    )
    assignment_rows = query_many(
        db,
        query.SQL_006,
        {"project_id": project_id},
    )
    project["assignmentHistory"] = [_assignment_resource(row) for row in assignment_rows]
    return success_response(data=project, settings=settings)
