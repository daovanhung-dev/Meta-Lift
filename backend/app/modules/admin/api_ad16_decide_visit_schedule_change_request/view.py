"""View điều phối API 16 Admin."""

from datetime import UTC, datetime, time, timedelta
from typing import Annotated
from uuid import UUID
from zoneinfo import ZoneInfo

from fastapi import Depends, Header, Path, Request
from fastapi.responses import JSONResponse
from sqlalchemy.orm import Session

from app.core.config import Settings
from app.core.database import execute_query, get_db, query_one
from app.core.responses import ApiResponse, error_response, success_response
from app.core.security.authorization import AuthenticatedPrincipal
from app.modules.admin.api_ad16_decide_visit_schedule_change_request import query
from app.modules.admin.api_ad16_decide_visit_schedule_change_request.models import (
    ScheduleDecisionRequest,
)
from app.modules.admin.shared import (
    _audit,
    _command_complete,
    _command_start,
    _replayed_response,
    _resource_not_found,
    _resource_state_conflict,
    _schedule_change_summary,
    _schedule_resource,
    _validate_idempotency_key,
    get_global_admin,
)


# Xử lý duyệt hoặc từ chối request lịch, thay schedule và cập nhật outbox.
def decide_schedule_change(
    request_id: Annotated[UUID, Path(alias="requestId")],
    payload: ScheduleDecisionRequest,
    request: Request,
    principal: Annotated[AuthenticatedPrincipal, Depends(get_global_admin)],
    db: Annotated[Session, Depends(get_db)],
    idempotency_key: Annotated[str | None, Header(alias="Idempotency-Key")] = None,
) -> ApiResponse | JSONResponse:
    settings: Settings = request.app.state.settings
    return _decide_schedule_command(request_id, payload, db, principal, idempotency_key, settings)


# Ghi quyết định lịch cùng lịch thay thế, reminder outbox, audit và replay.
def _decide_schedule_command(
    request_id: UUID,
    payload: ScheduleDecisionRequest,
    db: Session,
    principal: AuthenticatedPrincipal,
    idempotency_key: str | None,
    settings: Settings,
) -> ApiResponse | JSONResponse:
    key_error = _validate_idempotency_key(idempotency_key, settings)
    if key_error:
        return key_error
    operation = "admin.schedule_change_decision"
    started = _command_start(
        db,
        principal.user_id,
        operation,
        idempotency_key or "",
        payload.model_dump(mode="json") | {"requestId": str(request_id)},
        settings,
    )
    if isinstance(started, JSONResponse):
        db.rollback()
        return started
    if started is not None:
        db.rollback()
        return _replayed_response(started, settings)
    try:
        change = query_one(
            db,
            query.SQL_001,
            {"id": request_id},
        )
        if change is None:
            db.rollback()
            return _resource_not_found(settings)
        if change["status"] != "PENDING":
            db.rollback()
            return error_response(
                status_code=409,
                business_code=settings.constants.schedule_pending_error,
                message="Yêu cầu đổi/hủy lịch không còn chờ quyết định.",
                settings=settings,
            )
        original = query_one(
            db,
            query.SQL_002,
            {"id": change["schedule_id"]},
        )
        if original is None:
            db.rollback()
            return _resource_not_found(settings)
        if (
            payload.decision == "APPROVE"
            and change["requested_action"] == "CANCEL"
            and payload.replacementSchedule is not None
        ):
            db.rollback()
            return error_response(
                status_code=422,
                business_code=settings.constants.invalid_field,
                message="Yêu cầu CANCEL không nhận replacementSchedule.",
                settings=settings,
            )
        replacement = None
        reminder_series = None
        reason = payload.reason.strip() if payload.reason else None
        if payload.decision == "APPROVE" and change["requested_action"] == "RESCHEDULE":
            if payload.replacementSchedule is None:
                db.rollback()
                return error_response(
                    status_code=422,
                    business_code=settings.constants.schedule_replacement_required,
                    message="Duyệt đổi lịch cần replacementSchedule.",
                    settings=settings,
                )
            new_time = payload.replacementSchedule.scheduledAt
            new_purpose = payload.replacementSchedule.purpose
            if new_time is None or new_purpose is None:
                db.rollback()
                return error_response(
                    status_code=422,
                    business_code=settings.constants.schedule_replacement_required,
                    message="Lịch thay thế cần scheduledAt và purpose.",
                    settings=settings,
                )
            if (
                new_time.tzinfo is None
                or new_time.utcoffset() is None
                or new_time <= datetime.now(UTC)
            ):
                db.rollback()
                return error_response(
                    status_code=422,
                    business_code=settings.constants.schedule_invalid_datetime,
                    message="Lịch thay thế phải nằm trong tương lai.",
                    settings=settings,
                )
            updated = query_one(
                db,
                query.SQL_004,
                {"id": original["id"]},
            )
            if updated is None:
                db.rollback()
                return _resource_state_conflict(settings)
            execute_query(
                db,
                query.SQL_005,
                {"schedule_id": original["id"]},
            )
            execute_query(
                db,
                query.SQL_006,
                {"schedule_id": original["id"]},
            )
            replacement = query_one(
                db,
                query.SQL_007,
                {
                    "site_id": original["site_id"],
                    "project_id": original["project_id"],
                    "technician_id": original["technician_id"],
                    "scheduled_at": new_time,
                    "purpose": new_purpose,
                    "original_id": original["id"],
                },
            )
            if replacement is None:
                raise RuntimeError("Không tạo được lịch thay thế.")
            if new_purpose in {"PIT", "CONSTRUCTION_CHECK"}:
                series = query_one(
                    db,
                    query.SQL_008,
                    {"schedule_id": replacement["scheduleId"]},
                )
                if series is None:
                    raise RuntimeError("Không tạo được reminder series.")
                reminder_series = {"status": "ACTIVE", "dayCount": 3}
                business_timezone = ZoneInfo(settings.constants.business_timezone)
                local_date = new_time.astimezone(business_timezone).date()
                now_local = datetime.now(business_timezone)
                for days_before in (3, 2, 1):
                    reminder_date = local_date - timedelta(days=days_before)
                    reminder_time = datetime.combine(
                        reminder_date, time(9, 0), tzinfo=business_timezone
                    )
                    if reminder_time > now_local:
                        execute_query(
                            db,
                            query.SQL_012,
                            {
                                "series_id": series["id"],
                                "recipient_id": original["technician_id"],
                                "scheduled_date": reminder_date,
                            },
                        )
        elif payload.decision == "APPROVE" and change["requested_action"] == "CANCEL":
            updated = query_one(
                db,
                query.SQL_009,
                {"id": original["id"]},
            )
            if updated is None:
                db.rollback()
                return _resource_state_conflict(settings)
            execute_query(
                db,
                query.SQL_010,
                {"schedule_id": original["id"]},
            )
            execute_query(
                db,
                query.SQL_011,
                {"schedule_id": original["id"]},
            )
        new_status = "APPROVED" if payload.decision == "APPROVE" else "REJECTED"
        execute_query(
            db,
            query.SQL_003,
            {
                "status": new_status,
                "reason": reason,
                "actor_id": principal.user_id,
                "id": request_id,
            },
        )
        execute_query(
            db,
            """INSERT INTO metalift.engineer_notifications
               (recipient_technician_id, kind, message, reference_type, reference_id)
               VALUES (:technician_id, 'SCHEDULE_DECISION',
                       'Admin đã xử lý yêu cầu đổi hoặc hủy lịch.',
                       'SCHEDULE_CHANGE_REQUEST', :request_id)""",
            {"technician_id": original["technician_id"], "request_id": request_id},
        )
        _audit(
            db,
            actor_id=principal.user_id,
            action=f"SCHEDULE_CHANGE_{payload.decision}_{change['requested_action']}",
            entity_type="SCHEDULE_CHANGE_REQUEST",
            entity_id=request_id,
            reason=reason,
        )
        request_summary = _schedule_change_summary(db, request_id)
        original_resource = _schedule_resource(db, original["id"])
        code = (
            settings.constants.schedule_rejected
            if payload.decision == "REJECT"
            else settings.constants.schedule_rescheduled
            if change["requested_action"] == "RESCHEDULE"
            else settings.constants.schedule_cancelled
        )
        result = {
            "request": request_summary,
            "originalSchedule": original_resource,
            "replacementSchedule": replacement,
            "reminderSeries": reminder_series,
        }
        _command_complete(
            db,
            principal.user_id,
            operation,
            idempotency_key or "",
            started,
            code,
            result,
            200,
        )
        db.commit()
        return success_response(business_code=code, data=result, settings=settings)
    except Exception:
        db.rollback()
        raise
