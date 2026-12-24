"""View điều phối API 19 Admin."""

from typing import Annotated
from uuid import UUID

from fastapi import Depends, Header, Path, Request
from fastapi.responses import JSONResponse
from sqlalchemy.orm import Session

from app.core.config import Settings
from app.core.database import execute_query, get_db, query_one
from app.core.responses import ApiResponse, error_response, success_response
from app.core.security.authorization import AuthenticatedPrincipal
from app.modules.admin.api_ad19_decide_site_visit_location_review import query
from app.modules.admin.api_ad19_decide_site_visit_location_review.models import (
    LocationDecisionRequest,
)
from app.modules.admin.shared import (
    _audit,
    _command_complete,
    _command_start,
    _replayed_response,
    _resource_not_found,
    _resource_state_conflict,
    _validate_idempotency_key,
    get_global_admin,
)


# Ghi quyết định vị trí sau khi khóa SiteVisit đang chờ xử lý.
def decide_location_review(
    site_visit_id: Annotated[UUID, Path(alias="siteVisitId")],
    payload: LocationDecisionRequest,
    request: Request,
    principal: Annotated[AuthenticatedPrincipal, Depends(get_global_admin)],
    db: Annotated[Session, Depends(get_db)],
    idempotency_key: Annotated[str | None, Header(alias="Idempotency-Key")] = None,
) -> ApiResponse | JSONResponse:
    settings: Settings = request.app.state.settings
    return _decide_location_command(
        site_visit_id, payload, db, principal, idempotency_key, settings
    )


# Cập nhật ngoại lệ GPS, yêu cầu xác nhận khi GPS thiếu và lưu audit.
def _decide_location_command(
    site_visit_id: UUID,
    payload: LocationDecisionRequest,
    db: Session,
    principal: AuthenticatedPrincipal,
    idempotency_key: str | None,
    settings: Settings,
) -> ApiResponse | JSONResponse:
    key_error = _validate_idempotency_key(idempotency_key, settings)
    if key_error:
        return key_error
    reason = payload.reason.strip() if payload.reason else None
    if payload.decision in {"REJECT", "OVERRIDE"} and not reason:
        return error_response(
            status_code=422,
            business_code=settings.constants.visit_reason_required,
            message="Từ chối hoặc ghi đè GPS cần reason.",
            settings=settings,
        )
    operation = "admin.location_review_decision"
    started = _command_start(
        db,
        principal.user_id,
        operation,
        idempotency_key or "",
        payload.model_dump(mode="json") | {"siteVisitId": str(site_visit_id)},
        settings,
    )
    if isinstance(started, JSONResponse):
        db.rollback()
        return started
    if started is not None:
        db.rollback()
        return _replayed_response(started, settings)
    try:
        visit = query_one(
            db,
            query.SQL_001,
            {"id": site_visit_id},
        )
        if visit is None or (
            visit["gps_status"] != "MISSING"
            and (
                (
                    visit["distance_meters"] is None
                    or visit["distance_meters"] <= settings.constants.gps_max_distance_meters
                )
                and (
                    visit["latest_accuracy_meters"] is None
                    or visit["latest_accuracy_meters"] <= settings.constants.gps_max_distance_meters
                )
            )
        ):
            db.rollback()
            return _resource_not_found(settings)
        if visit["review_status"] != "PENDING":
            db.rollback()
            return _resource_state_conflict(settings)
        if (
            payload.decision == "APPROVE"
            and visit["gps_status"] == "MISSING"
            and visit["technician_confirmed_at"] is None
        ):
            db.rollback()
            return error_response(
                status_code=409,
                business_code=settings.constants.visit_confirmation_required,
                message="Kỹ thuật cần xác nhận trước khi duyệt SiteVisit thiếu GPS.",
                settings=settings,
            )
        status = {
            "APPROVE": "APPROVED",
            "REJECT": "REJECTED",
            "OVERRIDE": "OVERRIDDEN",
        }[payload.decision]
        recognized = payload.decision in {"APPROVE", "OVERRIDE"}
        row = query_one(
            db,
            query.SQL_002,
            {
                "status": status,
                "recognized": recognized,
                "actor_id": principal.user_id,
                "reason": reason,
                "id": site_visit_id,
            },
        )
        execute_query(
            db,
            query.SQL_003,
            {"status": status, "reason": reason, "site_visit_id": site_visit_id},
        )
        execute_query(
            db,
            """INSERT INTO metalift.engineer_notifications
               (recipient_technician_id, kind, message, reference_type, reference_id)
               VALUES (:technician_id, 'LOCATION_REVIEW',
                       'Admin đã xử lý xác minh vị trí buổi công trình.',
                       'SITE_VISIT', :site_visit_id)""",
            {"technician_id": visit["technician_id"], "site_visit_id": site_visit_id},
        )
        _audit(
            db,
            actor_id=principal.user_id,
            action=f"LOCATION_REVIEW_{payload.decision}",
            entity_type="SITE_VISIT",
            entity_id=site_visit_id,
            reason=reason,
        )
        code = {
            "APPROVE": settings.constants.visit_approved,
            "OVERRIDE": settings.constants.visit_overridden,
            "REJECT": settings.constants.visit_rejected,
        }[payload.decision]
        _command_complete(
            db,
            principal.user_id,
            operation,
            idempotency_key or "",
            started,
            code,
            row,
            200,
        )
        db.commit()
        return success_response(business_code=code, data=row, settings=settings)
    except Exception:
        db.rollback()
        raise
