"""Điều phối API nghiệp vụ kỹ thuật."""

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
from app.modules.engineer.api_en08_create_visit_schedule import query
from app.modules.engineer.models import VisitScheduleCreate
from app.modules.engineer.shared_commands import (
    _active_assignment,
    _audit_engineer,
    _begin_command,
    _enqueue_visit_reminders,
)
from app.modules.guest.shared import enqueue_initial_survey_notifications
from app.utils.authorization import AuthenticatedPrincipal, get_active_technician


# Tạo lịch công trình và ghi reminder outbox nếu là PIT/CONSTRUCTION_CHECK.
def create_visit_schedule(
    project_id: Annotated[UUID, Path(alias="projectId")],
    payload: VisitScheduleCreate,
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
        "engineer.create_visit_schedule",
        idempotency_key,
        payload.model_dump(mode="json") | {"projectId": str(project_id)},
    )
    if replay is not None:
        return replay
    try:
        assignment = _active_assignment(db, project_id, principal.user_id)
        site = query_one(
            db,
            query.SQL_01,
            {"site_id": payload.site_id, "project_id": project_id},
        )
        if site is None:
            db.rollback()
            return error_response(status_code=404, settings=settings)
        if assignment is None:
            db.rollback()
            return error_response(
                status_code=403,
                business_code=settings.constants.admin_scope_denied,
                message="Project không thuộc assignment ACTIVE của Kỹ thuật hiện tại.",
                settings=settings,
            )
        duplicate = query_one(
            db,
            query.SQL_02,
            {
                "site_id": payload.site_id,
                "project_id": project_id,
                "purpose": payload.purpose,
                "scheduled_at": payload.scheduled_at,
            },
        )
        if duplicate is not None:
            db.rollback()
            return error_response(
                status_code=409,
                business_code=settings.constants.resource_conflict,
                message="Lịch cùng Site, purpose và thời điểm đã tồn tại.",
                settings=settings,
            )
        project = query_one(
            db,
            query.SQL_03,
            {"project_id": project_id},
        )
        if project is None or project["stage"] in {"COMPLETED", "HANDOVER", "INSTALLATION"}:
            db.rollback()
            return error_response(
                status_code=409,
                business_code=settings.constants.resource_state_conflict,
                settings=settings,
            )
        if payload.purpose in {"PIT", "CONSTRUCTION_CHECK"} and (
            site["latitude"] is None or site["longitude"] is None
        ):
            db.rollback()
            return error_response(
                status_code=409,
                business_code=settings.constants.resource_state_conflict,
                message="Site chưa có tọa độ đích cho lịch PIT/kiểm tra.",
                settings=settings,
            )
        schedule = query_one(
            db,
            query.SQL_04,
            {
                "site_id": payload.site_id,
                "project_id": project_id,
                "technician_id": principal.user_id,
                "scheduled_at": payload.scheduled_at,
                "purpose": payload.purpose,
            },
        )
        if schedule is None or key is None:
            raise RuntimeError("Không tạo được lịch khảo sát.")
        schedule["replacesScheduleId"] = None
        schedule["siteVisitId"] = None
        schedule["reminderSeries"] = None
        if payload.purpose in {"PIT", "CONSTRUCTION_CHECK"}:
            _enqueue_visit_reminders(
                db, schedule["scheduleId"], principal.user_id, payload.scheduled_at, settings
            )
            schedule["reminderSeries"] = query_one(
                db,
                query.SQL_05,
                {"schedule_id": schedule["scheduleId"]},
            )
        elif payload.purpose == "INITIAL_SURVEY":
            enqueue_initial_survey_notifications(
                db,
                project_id=project_id,
                schedule_id=schedule["scheduleId"],
                settings=settings,
            )
            execute_query(
                db,
                query.SQL_06,
                {"project_id": project_id, "schedule_id": schedule["scheduleId"]},
            )
        execute_query(
            db,
            query.SQL_07,
            {"technician_id": principal.user_id, "schedule_id": schedule["scheduleId"]},
        )
        _audit_engineer(
            db,
            principal.user_id,
            "VISIT_SCHEDULE_CREATED",
            "VISIT_SCHEDULE",
            schedule["scheduleId"],
        )
        _command_complete(
            db,
            principal.user_id,
            "engineer.create_visit_schedule",
            key,
            None,
            settings.constants.schedule_created,
            schedule,
            201,
        )
        db.commit()
        return success_response(
            business_code=settings.constants.schedule_created, data=schedule, settings=settings
        )
    except IntegrityError:
        db.rollback()
        return error_response(
            status_code=409, business_code=settings.constants.resource_conflict, settings=settings
        )
    except Exception:
        db.rollback()
        raise
