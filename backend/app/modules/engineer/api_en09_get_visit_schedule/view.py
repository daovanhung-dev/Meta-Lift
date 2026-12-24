"""View điều phối API 09 Engineer."""

from typing import Annotated
from uuid import UUID

from fastapi import Depends, Path, Request
from fastapi.responses import JSONResponse
from sqlalchemy.orm import Session

from app.core.config import Settings
from app.core.database import get_db, query_many, query_one
from app.core.responses import ApiResponse, error_response, success_response
from app.core.security.authorization import AuthenticatedPrincipal, get_active_technician
from app.modules.engineer.api_en09_get_visit_schedule import query
from app.modules.engineer.shared import project_read_access


# Trả lịch, reminder, yêu cầu đổi/hủy và SiteVisit nếu lịch đã có buổi.
def get_visit_schedule(
    schedule_id: Annotated[UUID, Path(alias="scheduleId")],
    request: Request,
    principal: Annotated[AuthenticatedPrincipal, Depends(get_active_technician)],
    db: Annotated[Session, Depends(get_db)],
) -> ApiResponse | JSONResponse:
    settings: Settings = request.app.state.settings
    schedule = query_one(db, query.SQL_DETAIL, {"schedule_id": schedule_id})
    if schedule is None:
        return error_response(status_code=404, settings=settings)
    _scope, scope_error = project_read_access(
        db, schedule["projectId"], principal.user_id, settings
    )
    if scope_error is not None:
        return scope_error
    schedule["changeRequests"] = query_many(
        db, query.SQL_CHANGE_REQUESTS, {"schedule_id": schedule_id}
    )
    schedule["siteVisit"] = query_one(db, query.SQL_SITE_VISIT, {"schedule_id": schedule_id})
    return success_response(data=schedule, settings=settings)
