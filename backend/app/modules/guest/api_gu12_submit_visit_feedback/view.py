"""View điều phối API Guest gửi feedback SiteVisit."""

from typing import Annotated
from uuid import UUID

from fastapi import Depends, Header, Path, Request
from fastapi.responses import JSONResponse
from sqlalchemy.exc import IntegrityError
from sqlalchemy.orm import Session

from app.core.config import Settings
from app.core.database import execute_query, get_db, query_one
from app.core.responses import ApiResponse, error_response, success_response
from app.core.security.authorization import AuthenticatedPrincipal, get_active_customer
from app.modules.admin.shared import (
    _command_complete,
    _command_start,
    _replayed_response,
    _validate_idempotency_key,
)
from app.modules.guest.api_gu12_submit_visit_feedback import query
from app.modules.guest.api_gu12_submit_visit_feedback.models import SubmitVisitFeedbackRequest


# Ghi một feedback bất biến cho SiteVisit thuộc Project đã liên kết với Customer.
def submit_visit_feedback(
    project_id: Annotated[UUID, Path(alias="projectId")],
    site_visit_id: Annotated[UUID, Path(alias="siteVisitId")],
    payload: SubmitVisitFeedbackRequest,
    request: Request,
    principal: Annotated[AuthenticatedPrincipal, Depends(get_active_customer)],
    db: Annotated[Session, Depends(get_db)],
    idempotency_key: Annotated[str | None, Header(alias="Idempotency-Key")] = None,
) -> ApiResponse | JSONResponse:
    settings: Settings = request.app.state.settings
    key_error = _validate_idempotency_key(idempotency_key, settings)
    if key_error:
        return key_error
    operation = "guest.submit_visit_feedback"
    key = idempotency_key or ""
    command = payload.model_dump(mode="json") | {
        "projectId": str(project_id),
        "siteVisitId": str(site_visit_id),
    }
    started = _command_start(db, principal.user_id, operation, key, command, settings)
    if isinstance(started, JSONResponse):
        db.rollback()
        return started
    if started is not None:
        db.rollback()
        return _replayed_response(started, settings)
    try:
        visit = query_one(
            db,
            query.SQL_VISIT,
            {
                "project_id": project_id,
                "site_visit_id": site_visit_id,
                "customer_id": principal.user_id,
            },
        )
        if visit is None:
            db.rollback()
            return error_response(status_code=404, settings=settings)
        feedback = query_one(
            db,
            query.SQL_INSERT,
            {
                "site_visit_id": site_visit_id,
                "project_id": project_id,
                "technician_id": visit["technicianId"],
                "customer_id": principal.user_id,
                "customer_display_name": visit["customerDisplayName"],
                "rating": payload.rating,
                "comment": payload.comment,
            },
        )
        if feedback is None:
            db.rollback()
            return error_response(
                status_code=409,
                business_code=settings.constants.resource_conflict,
                message="Khách hàng đã đánh giá buổi công trình này.",
                settings=settings,
            )
        execute_query(
            db,
            """INSERT INTO metalift.audit_events
               (actor_id, actor_role, action, entity_type, entity_id)
               VALUES (:actor_id, 'CUSTOMER', 'GUEST_VISIT_FEEDBACK_SUBMITTED',
                       'VISIT_FEEDBACK', :entity_id)""",
            {"actor_id": principal.user_id, "entity_id": feedback["feedbackId"]},
        )
        _command_complete(
            db,
            principal.user_id,
            operation,
            key,
            started,
            settings.constants.visit_feedback_created,
            feedback,
            201,
        )
        db.commit()
        return success_response(
            business_code=settings.constants.visit_feedback_created,
            data=feedback,
            settings=settings,
        )
    except IntegrityError:
        db.rollback()
        return error_response(
            status_code=409,
            business_code=settings.constants.resource_conflict,
            message="Khách hàng đã đánh giá buổi công trình này.",
            settings=settings,
        )
    except Exception:
        db.rollback()
        raise
