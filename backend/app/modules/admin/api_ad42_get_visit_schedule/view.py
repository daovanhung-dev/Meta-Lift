"""View điều phối API AD42."""

from typing import Annotated
from uuid import UUID

from fastapi import Depends, Path, Request
from fastapi.responses import JSONResponse
from sqlalchemy.orm import Session

from app.core.config import Settings
from app.core.database import get_db, query_many, query_one
from app.core.responses import ApiResponse, success_response
from app.core.security.authorization import AuthenticatedPrincipal
from app.modules.admin.api_ad42_get_visit_schedule import query
from app.modules.admin.shared import _resource_not_found, get_global_admin


# Đọc lịch cùng chuỗi thay thế, request đổi lịch, lượt đến và outbox.
def get_visit_schedule(
    schedule_id: Annotated[UUID, Path(alias="scheduleId")],
    request: Request,
    principal: Annotated[AuthenticatedPrincipal, Depends(get_global_admin)],
    db: Annotated[Session, Depends(get_db)],
) -> ApiResponse | JSONResponse:
    settings: Settings = request.app.state.settings
    schedule = query_one(db, query.SQL_DETAIL, {"schedule_id": schedule_id})
    if schedule is None:
        return _resource_not_found(settings)
    schedule["changeRequestRefs"] = query_many(db, query.SQL_RELATED, {"schedule_id": schedule_id})
    schedule["reminders"] = query_many(db, query.SQL_REMINDERS, {"schedule_id": schedule_id})
    schedule["visitSummary"] = query_one(db, query.SQL_VISIT, {"schedule_id": schedule_id})
    return success_response(data=schedule, settings=settings)
