"""Điều phối API nghiệp vụ kỹ thuật."""

from typing import Annotated
from uuid import UUID

from fastapi import Depends, Header, Path, Request
from fastapi.responses import JSONResponse
from sqlalchemy.exc import IntegrityError
from sqlalchemy.orm import Session

from app.core.database import get_db, query_one
from app.core.responses import ApiResponse, error_response, success_response
from app.modules.admin.shared import (
    _command_complete,
)
from app.modules.engineer.api_en11_create_site_visit import query
from app.modules.engineer.models import SiteVisitCreate
from app.modules.engineer.shared_commands import _active_assignment, _audit_engineer, _begin_command
from app.utils.authorization import AuthenticatedPrincipal, get_active_technician


# Ghi nhận Technician đến theo lịch hiện hành.
def create_site_visit(
    schedule_id: Annotated[UUID, Path(alias="scheduleId")],
    payload: SiteVisitCreate,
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
        "engineer.create_site_visit",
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
        if schedule["status"] != "SCHEDULED":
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
        review_status = "NOT_REQUIRED" if schedule["purpose"] == "INITIAL_SURVEY" else "PENDING"
        visit = query_one(
            db,
            query.SQL_02,
            {
                "schedule_id": schedule_id,
                "project_id": schedule["project_id"],
                "site_id": schedule["site_id"],
                "technician_id": principal.user_id,
                "review_status": review_status,
                "visited_at": payload.visited_at,
            },
        )
        if visit is None or key is None:
            raise RuntimeError("Không tạo được SiteVisit.")
        visit_result = {
            "siteVisitId": visit["siteVisitId"],
            "scheduleId": visit["scheduleId"],
            "visitedAt": visit["visitedAt"],
            "status": visit["status"],
            "locationReviewStatus": (
                "NOT_REQUIRED" if review_status == "NOT_REQUIRED" else "NOT_SUBMITTED"
            ),
        }
        _audit_engineer(
            db, principal.user_id, "SITE_VISIT_CREATED", "SITE_VISIT", visit["siteVisitId"]
        )
        _command_complete(
            db,
            principal.user_id,
            "engineer.create_site_visit",
            key,
            None,
            settings.constants.visit_created,
            visit_result,
            201,
        )
        db.commit()
        return success_response(
            business_code=settings.constants.visit_created, data=visit_result, settings=settings
        )
    except IntegrityError:
        db.rollback()
        return error_response(
            status_code=409, business_code=settings.constants.resource_conflict, settings=settings
        )
    except Exception:
        db.rollback()
        raise
