"""View điều phối API 25 Engineer."""

from typing import Annotated, Literal

from fastapi import Depends, Query, Request
from fastapi.responses import JSONResponse
from sqlalchemy.orm import Session

from app.core.config import Settings
from app.core.database import get_db
from app.core.responses import ApiResponse
from app.core.security.authorization import AuthenticatedPrincipal, get_active_technician
from app.modules.engineer.api_en25_list_engineer_notifications import query
from app.modules.engineer.shared import OffsetDateTime, invalid_date_range, list_response


# Lọc notification theo loại, trạng thái đã đọc và thời gian tạo.
def list_engineer_notifications(
    request: Request,
    principal: Annotated[AuthenticatedPrincipal, Depends(get_active_technician)],
    db: Annotated[Session, Depends(get_db)],
    kind: Literal[
        "PROJECT_ASSIGNED",
        "VISIT_SCHEDULED",
        "VISIT_REMINDER",
        "SCHEDULE_DECISION",
        "LOCATION_REVIEW",
        "SERVICE_REMINDER",
    ]
    | None = None,
    is_read: Annotated[bool | None, Query(alias="isRead")] = None,
    from_at: Annotated[OffsetDateTime | None, Query(alias="from")] = None,
    to_at: Annotated[OffsetDateTime | None, Query(alias="to")] = None,
    page: Annotated[int, Query(ge=1)] = 1,
    page_size: Annotated[int, Query(alias="pageSize", ge=1, le=100)] = 20,
) -> ApiResponse | JSONResponse:
    settings: Settings = request.app.state.settings
    if from_at is not None and to_at is not None and from_at > to_at:
        return invalid_date_range(settings)
    return list_response(
        db,
        rows_sql=query.SQL_ROWS,
        count_sql=query.SQL_COUNT,
        params={
            "technician_id": principal.user_id,
            "kind": kind,
            "is_read": is_read,
            "from_at": from_at,
            "to_at": to_at,
        },
        page=page,
        page_size=page_size,
        settings=settings,
        message="Lấy danh sách thông báo thành công.",
    )
