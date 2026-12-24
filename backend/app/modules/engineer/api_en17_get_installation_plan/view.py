"""View điều phối API 17 Engineer."""

from typing import Annotated
from uuid import UUID

from fastapi import Depends, Path, Request
from fastapi.responses import JSONResponse
from sqlalchemy.orm import Session

from app.core.config import Settings
from app.core.database import get_db, query_many, query_one
from app.core.responses import ApiResponse, error_response, success_response
from app.core.security.authorization import AuthenticatedPrincipal, get_active_technician
from app.modules.engineer.api_en17_get_installation_plan import query
from app.modules.engineer.shared import project_read_access


# Trả thỏa thuận, version template, toàn bộ milestone, item và progress update.
def get_installation_plan(
    project_id: Annotated[UUID, Path(alias="projectId")],
    request: Request,
    principal: Annotated[AuthenticatedPrincipal, Depends(get_active_technician)],
    db: Annotated[Session, Depends(get_db)],
) -> ApiResponse | JSONResponse:
    settings: Settings = request.app.state.settings
    _scope, scope_error = project_read_access(db, project_id, principal.user_id, settings)
    if scope_error is not None:
        return scope_error
    plan = query_one(db, query.SQL_PLAN, {"project_id": project_id})
    if plan is None:
        return error_response(status_code=404, settings=settings)
    plan["milestones"] = query_many(db, query.SQL_MILESTONES, {"project_id": project_id})
    plan["progressUpdates"] = query_many(
        db, query.SQL_PROGRESS_UPDATES, {"plan_id": plan["installationPlanId"]}
    )
    return success_response(data=plan, settings=settings)
