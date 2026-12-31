"""Điều phối API bảo trì."""

from datetime import datetime
from uuid import UUID
from zoneinfo import ZoneInfo

from fastapi import HTTPException, Request

from app.core.database import execute_query, query_one
from app.core.responses import ApiResponse, success_response
from app.modules.guest.shared import audit_guest_action
from app.modules.maintenance.api_mt04_reschedule import query
from app.modules.maintenance.models import Reschedule
from app.modules.maintenance.reminders import enqueue_service_reminders, supersede_service_reminders
from app.modules.maintenance.service import DB, Tech


# Ghi lịch đổi hẹn trước khi thực hiện và lập lại các thông báo liên quan.
def reschedule(
    identifier: UUID,
    body: Reschedule,
    request: Request,
    db: DB,
    tech: Tech,
) -> ApiResponse:
    settings = request.app.state.settings
    service_role = query_one(
        db,
        query.SQL_01,
        {"actor": tech.user_id},
    )
    if service_role is None:
        raise HTTPException(403, "Cần chức trách Phòng Bảo trì để đổi lịch.")
    today = datetime.now(ZoneInfo(settings.constants.business_timezone)).date()
    if body.scheduledAt <= today:
        raise HTTPException(422, "Ngày hẹn mới phải sau ngày hiện tại.")
    current = query_one(
        db,
        query.SQL_02,
        {"id": identifier, "actor": tech.user_id},
    )
    if current is None:
        raise HTTPException(409, "Lịch không còn hoạt động hoặc không thuộc Kỹ thuật viên.")
    if query_one(
        db,
        query.SQL_03,
        {"id": identifier},
    ):
        raise HTTPException(409, "Không thể đổi lịch sau khi đã check-in.")
    if body.scheduledAt == current["scheduled_at"]:
        raise HTTPException(409, "Ngày hẹn mới trùng lịch hiện tại.")
    execute_query(
        db,
        query.SQL_04,
        {
            "id": identifier,
            "previous": current["scheduled_at"],
            "next": body.scheduledAt,
            "reason": body.reason.strip(),
            "actor": tech.user_id,
        },
    )
    execute_query(
        db,
        query.SQL_05,
        {"id": identifier, "next": body.scheduledAt},
    )
    execute_query(
        db,
        query.SQL_06,
        {"id": identifier, "actor": tech.user_id, "reason": body.reason.strip()},
    )
    supersede_service_reminders(db, identifier)
    enqueue_service_reminders(
        db,
        identifier,
        tech.user_id,
        body.scheduledAt,
        settings,
        include_service_day=True,
    )
    audit_guest_action(
        db,
        actor_id=tech.user_id,
        actor_role=tech.role,
        action="SERVICE_RESCHEDULED",
        entity_type="SERVICE_SCHEDULE",
        entity_id=identifier,
    )
    db.commit()
    return success_response(
        data={"serviceScheduleId": identifier, "scheduledAt": body.scheduledAt},
        settings=settings,
    )
