"""Các command Engineer thuộc assignment hiện hành."""

from datetime import datetime, time, timedelta
from uuid import UUID
from zoneinfo import ZoneInfo

from fastapi.responses import JSONResponse
from sqlalchemy.orm import Session

from app.core.config import Settings
from app.core.database import execute_query, query_one
from app.modules.admin.shared import (
    _command_start,
    _replayed_response,
    _validate_idempotency_key,
)
from app.modules.engineer import shared_commands_query as query


# Bắt đầu command Engineer với idempotency key của API contract.
def _begin_command(
    db: Session,
    settings: Settings,
    actor_id: UUID,
    operation: str,
    key: str | None,
    payload: dict[str, object],
) -> tuple[str | None, JSONResponse | None]:
    key_error = _validate_idempotency_key(key, settings)
    if key_error:
        db.rollback()
        return None, key_error
    started = _command_start(db, actor_id, operation, key or "", payload, settings)
    if isinstance(started, JSONResponse):
        db.rollback()
        return None, started
    if started is not None:
        db.rollback()
        return None, _replayed_response(started, settings)
    return key, None


# Xác nhận Project đang được phân công active cho Technician hiện tại.
def _active_assignment(
    db: Session,
    project_id: UUID,
    technician_id: UUID,
) -> dict[str, object] | None:
    return query_one(
        db,
        query.ACTIVE_ASSIGNMENT_1,
        {"project_id": project_id, "technician_id": technician_id},
    )


# Ghi audit event của Kỹ thuật cùng transaction với thay đổi nghiệp vụ.
def _audit_engineer(
    db: Session,
    actor_id: UUID,
    action: str,
    entity_type: str,
    entity_id: UUID,
) -> None:
    execute_query(
        db,
        query.AUDIT_ENGINEER_1,
        {
            "actor_id": actor_id,
            "action": action,
            "entity_type": entity_type,
            "entity_id": entity_id,
        },
    )


# Tạo một reminder outbox cho mỗi ngày D-3, D-2 và D-1 của lịch.
def _enqueue_visit_reminders(
    db: Session,
    schedule_id: UUID,
    technician_id: UUID,
    scheduled_at: datetime,
    settings: Settings,
) -> None:
    timezone_name = settings.constants.business_timezone
    business_tz = ZoneInfo(timezone_name)
    local_date = scheduled_at.astimezone(business_tz).date()
    now_local = datetime.now(business_tz)
    series = query_one(
        db,
        query.ENQUEUE_VISIT_REMINDERS_1,
        {"schedule_id": schedule_id},
    )
    if series is None:
        raise RuntimeError("Không tạo được ReminderSeries.")
    for days_before in (3, 2, 1):
        reminder_date = local_date - timedelta(days=days_before)
        reminder_time = datetime.combine(reminder_date, time(9, 0), tzinfo=business_tz)
        if reminder_time > now_local:
            execute_query(
                db,
                query.ENQUEUE_VISIT_REMINDERS_2,
                {
                    "series_id": series["id"],
                    "recipient_id": technician_id,
                    "scheduled_date": reminder_date,
                },
            )
