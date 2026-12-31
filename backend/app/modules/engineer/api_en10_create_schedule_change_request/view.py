"""Điều phối API nghiệp vụ kỹ thuật."""

from datetime import UTC, datetime
from typing import Annotated
from uuid import UUID

from fastapi import Depends, Header, Path, Request
from fastapi.responses import JSONResponse
from sqlalchemy.exc import IntegrityError
from sqlalchemy.orm import Session

from app.core.database import execute_query, get_db, query_one
from app.core.responses import ApiResponse, error_response, success_response
from app.modules.admin.shared import (
    _command_complete,
)
from app.modules.engineer.api_en10_create_schedule_change_request import query
from app.modules.engineer.models import ScheduleChangeCreate
from app.modules.engineer.shared_commands import _active_assignment, _audit_engineer, _begin_command
from app.utils.authorization import AuthenticatedPrincipal, get_active_technician


# Gửi yêu cầu đổi hoặc hủy lịch cho Admin mà chưa sửa lịch hiện hành.
def create_schedule_change_request(
    schedule_id: Annotated[UUID, Path(alias="scheduleId")],
    payload: ScheduleChangeCreate,
    request: Request,
    principal: Annotated[AuthenticatedPrincipal, Depends(get_active_technician)],
    db: Annotated[Session, Depends(get_db)],
    idempotency_key: Annotated[str | None, Header(alias="Idempotency-Key")] = None,
) -> ApiResponse | JSONResponse:
    settings = request.app.state.settings
    key, replay = _begin_command(
        db,
        settings,
        principal.user_id,
        "engineer.create_schedule_change_request",
        idempotency_key,
        payload.model_dump(mode="json") | {"scheduleId": str(schedule_id)},
    )
    if replay is not None:
        return replay
    try:
        schedule = query_one(
            db,
            query.SQL_01,
            {"schedule_id": schedule_id},
        )
        if schedule is None or schedule["technician_id"] != principal.user_id:
            db.rollback()
            return error_response(status_code=404, settings=settings)
        if schedule["status"] != "SCHEDULED" or schedule["scheduled_at"] <= datetime.now(UTC):
            db.rollback()
            return error_response(
                status_code=409,
                business_code=settings.constants.resource_state_conflict,
                settings=settings,
            )
        if _active_assignment(db, schedule["project_id"], principal.user_id) is None:
            db.rollback()
            return error_response(
                status_code=403,
                business_code=settings.constants.admin_scope_denied,
                settings=settings,
            )
        reminder_series = query_one(
            db,
            query.SQL_02,
            {"schedule_id": schedule_id},
        )
        site_visit = query_one(
            db,
            query.SQL_03,
            {"schedule_id": schedule_id},
        )
        request_row = query_one(
            db,
            query.SQL_04,
            {
                "schedule_id": schedule_id,
                "project_id": schedule["project_id"],
                "action": payload.requested_action,
                "requester_id": principal.user_id,
                "reason": payload.reason,
                "requested_datetime": payload.requested_datetime,
            },
        )
        if request_row is None or key is None:
            raise RuntimeError("Không lưu được yêu cầu đổi lịch.")
        request_row["siteId"] = schedule["site_id"]
        request_row["originalSchedule"] = {
            "scheduleId": schedule["id"],
            "projectId": schedule["project_id"],
            "siteId": schedule["site_id"],
            "technicianId": schedule["technician_id"],
            "scheduledAt": schedule["scheduled_at"],
            "purpose": schedule["purpose"],
            "status": schedule["status"],
            "replacesScheduleId": schedule["replaces_schedule_id"],
            "reminderSeries": reminder_series,
            "siteVisitId": site_visit["id"] if site_visit is not None else None,
            "createdAt": schedule["created_at"],
        }
        execute_query(
            db,
            query.SQL_05,
            {"request_id": request_row["requestId"]},
        )
        _audit_engineer(
            db,
            principal.user_id,
            "SCHEDULE_CHANGE_REQUESTED",
            "SCHEDULE_CHANGE_REQUEST",
            request_row["requestId"],
        )
        _command_complete(
            db,
            principal.user_id,
            "engineer.create_schedule_change_request",
            key,
            None,
            settings.constants.created,
            request_row,
            201,
        )
        db.commit()
        return success_response(
            business_code=settings.constants.created,
            data=request_row,
            settings=settings,
        )
    except IntegrityError:
        db.rollback()
        return error_response(
            status_code=409,
            business_code=settings.constants.resource_state_conflict,
            message="Lịch đã có một yêu cầu đổi hoặc hủy đang chờ.",
            settings=settings,
        )
    except Exception:
        db.rollback()
        raise
