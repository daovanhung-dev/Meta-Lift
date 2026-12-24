"""View điều phối API AD50."""

from typing import Annotated
from uuid import UUID

from fastapi import Depends, Path, Request
from fastapi.responses import JSONResponse
from sqlalchemy.orm import Session

from app.core.config import Settings
from app.core.database import get_db, query_one
from app.core.responses import ApiResponse, success_response
from app.core.security.authorization import AuthenticatedPrincipal
from app.modules.admin.api_ad50_get_service_schedule import query
from app.modules.admin.shared import _resource_not_found, get_global_admin


# Trả chi tiết lịch hậu mãi và trạng thái outbox đã ghi.
def get_service_schedule(
    schedule_id: Annotated[UUID, Path(alias="scheduleId")],
    request: Request,
    principal: Annotated[AuthenticatedPrincipal, Depends(get_global_admin)],
    db: Annotated[Session, Depends(get_db)],
) -> ApiResponse | JSONResponse:
    settings: Settings = request.app.state.settings
    detail = query_one(
        db,
        query.SQL_DETAIL,
        {
            "schedule_id": schedule_id,
            "business_timezone": settings.constants.business_timezone,
        },
    )
    if detail is None:
        return _resource_not_found(settings)
    return success_response(data=detail, settings=settings)
