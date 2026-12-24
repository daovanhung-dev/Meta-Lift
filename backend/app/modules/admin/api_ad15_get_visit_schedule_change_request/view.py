"""View điều phối API 15 Admin."""

from typing import Annotated
from uuid import UUID

from fastapi import Depends, Path, Request
from fastapi.responses import JSONResponse
from sqlalchemy.orm import Session

from app.core.config import Settings
from app.core.database import get_db, query_one
from app.core.responses import ApiResponse, success_response
from app.core.security.authorization import AuthenticatedPrincipal
from app.modules.admin.api_ad15_get_visit_schedule_change_request import query
from app.modules.admin.shared import (
    _resource_not_found,
    _schedule_change_summary,
    _schedule_resource,
    get_global_admin,
)


# Đọc yêu cầu đổi/hủy cùng lý do và lịch gốc.
def get_schedule_change_request(
    request_id: Annotated[UUID, Path(alias="requestId")],
    request: Request,
    principal: Annotated[AuthenticatedPrincipal, Depends(get_global_admin)],
    db: Annotated[Session, Depends(get_db)],
) -> ApiResponse | JSONResponse:
    settings: Settings = request.app.state.settings
    summary = _schedule_change_summary(db, request_id)
    if summary is None:
        return _resource_not_found(settings)
    row = query_one(
        db,
        query.SQL_003,
        {"id": request_id},
    )
    summary.update(row or {})
    summary["originalSchedule"] = _schedule_resource(
        db,
        UUID(str(summary["scheduleId"])),
    )
    return success_response(data=summary, settings=settings)
