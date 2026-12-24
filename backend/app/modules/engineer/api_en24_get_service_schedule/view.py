"""View điều phối API 24 Engineer."""

from typing import Annotated
from uuid import UUID

from fastapi import Depends, Path, Request
from fastapi.responses import JSONResponse
from sqlalchemy.orm import Session

from app.core.config import Settings
from app.core.database import get_db, query_one
from app.core.responses import ApiResponse, error_response, success_response
from app.core.security.authorization import AuthenticatedPrincipal, get_active_technician
from app.modules.engineer.api_en24_get_service_schedule import query


# Trả lịch, địa chỉ Site và liên hệ chủ nhà chỉ khi lịch còn gắn caller.
def get_service_schedule(
    service_schedule_id: Annotated[UUID, Path(alias="serviceScheduleId")],
    request: Request,
    principal: Annotated[AuthenticatedPrincipal, Depends(get_active_technician)],
    db: Annotated[Session, Depends(get_db)],
) -> ApiResponse | JSONResponse:
    settings: Settings = request.app.state.settings
    schedule = query_one(
        db,
        query.SQL_DETAIL,
        {"service_schedule_id": service_schedule_id, "technician_id": principal.user_id},
    )
    if schedule is None:
        return error_response(status_code=404, settings=settings)
    return success_response(data=schedule, settings=settings)
