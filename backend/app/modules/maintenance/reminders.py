"""Tạo và hủy các reminder bảo trì trong outbox bền vững."""

from datetime import date, datetime, timedelta
from typing import Any, cast
from uuid import UUID
from zoneinfo import ZoneInfo

from sqlalchemy.engine import CursorResult
from sqlalchemy.orm import Session

from app.core.config import Settings
from app.core.database import execute_query
from app.modules.maintenance import reminders_query as sql_queries


# Tạo reminder D-3, D-2 và D-1 theo ngày địa phương, không gửi notification.
def enqueue_service_reminders(
    db: Session,
    schedule_id: UUID,
    technician_id: UUID,
    service_date: date,
    settings: Settings,
    *,
    include_service_day: bool = False,
) -> int:
    business_timezone = ZoneInfo(settings.constants.business_timezone)
    today = datetime.now(business_timezone).date()
    inserted_count = 0
    for days_before in (3, 2, 1, 0) if include_service_day else (3, 2, 1):
        reminder_date = service_date - timedelta(days=days_before)
        if reminder_date < today:
            continue
        result = cast(
            CursorResult[Any],
            execute_query(
                db,
                sql_queries.SQL_ENQUEUE_SERVICE_REMINDERS_1,
                {
                    "schedule_id": schedule_id,
                    "recipient_user_id": technician_id,
                    "scheduled_date": reminder_date,
                },
            ),
        )
        inserted_count += max(result.rowcount or 0, 0)
    return inserted_count


# Ngăn gửi các reminder chưa xử lý khi lịch dịch vụ đã đổi hoặc bị hủy.
def supersede_service_reminders(db: Session, schedule_id: UUID) -> int:
    result = cast(
        CursorResult[Any],
        execute_query(
            db,
            sql_queries.SQL_SUPERSEDE_SERVICE_REMINDERS_1,
            {"schedule_id": schedule_id},
        ),
    )
    return max(result.rowcount or 0, 0)
