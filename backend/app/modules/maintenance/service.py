import calendar
from datetime import date, datetime
from typing import Annotated
from uuid import UUID
from zoneinfo import ZoneInfo

from fastapi import Depends, HTTPException
from sqlalchemy.orm import Session

from app.core.config import Settings
from app.core.database import get_db, query_one
from app.modules.admin.shared import get_global_admin
from app.modules.maintenance import service_query as sql_queries
from app.modules.maintenance.reminders import enqueue_service_reminders
from app.utils.authorization import (
    AuthenticatedPrincipal,
    get_active_customer,
    get_active_media_user,
    get_active_technician,
)

DB = Annotated[Session, Depends(get_db)]
Admin = Annotated[AuthenticatedPrincipal, Depends(get_global_admin)]
Tech = Annotated[AuthenticatedPrincipal, Depends(get_active_technician)]
Guest = Annotated[AuthenticatedPrincipal, Depends(get_active_customer)]
Principal = Annotated[AuthenticatedPrincipal, Depends(get_active_media_user)]


# Cộng tháng theo lịch và giới hạn ngày cuối tháng đích.
def _add_calendar_months(value: date, months: int) -> date:
    month_index = value.year * 12 + value.month - 1 + months
    year, month_offset = divmod(month_index, 12)
    month = month_offset + 1
    day = min(value.day, calendar.monthrange(year, month)[1])
    return date(year, month, day)


# Sinh lịch từ ngày thực hiện gần nhất theo số tháng lịch.
def schedule(
    db: Session,
    settings: Settings,
    site: UUID,
    start: datetime,
    *,
    scheduled_at: date | None = None,
) -> UUID:
    plan = query_one(
        db,
        sql_queries.SQL_SCHEDULE_1,
        {"site": site},
    )
    if plan is None:
        raise HTTPException(409, "Cần phân công đội bảo trì trước khi tạo lịch.")
    start_date = start.astimezone(ZoneInfo(settings.constants.business_timezone)).date()
    service_date = scheduled_at or _add_calendar_months(start_date, int(plan["interval_months"]))
    row = query_one(
        db,
        sql_queries.SQL_SCHEDULE_2,
        plan | {"site": site, "date": service_date},
    )
    if row is None:
        raise HTTPException(409, "Không tạo được lịch bảo trì.")
    identifier: UUID = row["id"]
    enqueue_service_reminders(
        db,
        identifier,
        plan["technician_id"],
        service_date,
        settings,
        include_service_day=True,
    )
    return identifier


# Kiểm tra kỹ thuật, ngày đến hạn và tọa độ gốc theo lịch.
def due(
    db: Session,
    identifier: UUID,
    tech: UUID,
    *,
    today: date | None = None,
) -> dict[str, object]:
    row = query_one(
        db,
        sql_queries.SQL_DUE_1,
        {"id": identifier, "tech": tech, "today": today},
    )
    if not row:
        raise HTTPException(409, "Lịch chưa đến hạn hoặc không được giao cho bạn.")
    return row
