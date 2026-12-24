"""View điều phối API 23 Engineer."""

from datetime import date
from typing import Annotated, Literal
from zoneinfo import ZoneInfo

from fastapi import Depends, Query, Request
from fastapi.responses import JSONResponse
from sqlalchemy.orm import Session

from app.core.config import Settings
from app.core.database import get_db
from app.core.responses import ApiResponse
from app.core.security.authorization import AuthenticatedPrincipal, get_active_technician
from app.modules.engineer.api_en23_list_service_schedules import query
from app.modules.engineer.shared import OffsetDateTime, invalid_date_range, list_response


# Liệt kê lịch dịch vụ hiện hành theo loại và ngày ở múi giờ nghiệp vụ.
def list_service_schedules(
    request: Request,
    principal: Annotated[AuthenticatedPrincipal, Depends(get_active_technician)],
    db: Annotated[Session, Depends(get_db)],
    from_at: Annotated[OffsetDateTime | None, Query(alias="from")] = None,
    to_at: Annotated[OffsetDateTime | None, Query(alias="to")] = None,
    service_kind: Annotated[
        Literal["MAINTENANCE", "WARRANTY"] | None, Query(alias="serviceKind")
    ] = None,
    page: Annotated[int, Query(ge=1)] = 1,
    page_size: Annotated[int, Query(alias="pageSize", ge=1, le=100)] = 20,
) -> ApiResponse | JSONResponse:
    settings: Settings = request.app.state.settings
    if from_at is not None and to_at is not None and from_at > to_at:
        return invalid_date_range(settings)
    timezone = ZoneInfo(settings.constants.business_timezone)
    from_date: date | None = from_at.astimezone(timezone).date() if from_at else None
    to_date: date | None = to_at.astimezone(timezone).date() if to_at else None
    params: dict[str, object] = {
        "technician_id": principal.user_id,
        "service_kind": service_kind,
        "from_date": from_date,
        "to_date": to_date,
    }
    return list_response(
        db,
        rows_sql=query.SQL_ROWS,
        count_sql=query.SQL_COUNT,
        params=params,
        page=page,
        page_size=page_size,
        settings=settings,
        message="Lấy danh sách lịch dịch vụ thành công.",
    )
