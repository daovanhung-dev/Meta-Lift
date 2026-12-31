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
from app.modules.engineer.api_en13_create_location_check import query
from app.modules.engineer.models import LocationCheckCreate
from app.modules.engineer.shared_commands import _active_assignment, _audit_engineer, _begin_command
from app.utils.authorization import AuthenticatedPrincipal, get_active_technician
from app.utils.geo import distance_meters


# Ghi bằng chứng vị trí bất biến và tự công nhận GPS trong giới hạn cấu hình.
def create_location_check(
    site_visit_id: Annotated[UUID, Path(alias="siteVisitId")],
    payload: LocationCheckCreate,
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
        "engineer.create_location_check",
        idempotency_key,
        payload.model_dump(mode="json") | {"siteVisitId": str(site_visit_id)},
    )
    if replay is not None:
        return replay
    try:
        visit = query_one(
            db,
            query.SQL_01,
            {"site_visit_id": site_visit_id},
        )
        if visit is None or visit["technician_id"] != principal.user_id:
            db.rollback()
            return error_response(status_code=404, settings=settings)
        if _active_assignment(db, visit["project_id"], principal.user_id) is None:
            db.rollback()
            return error_response(
                status_code=403,
                business_code=settings.constants.admin_scope_denied,
                settings=settings,
            )
        if visit["purpose"] == "INITIAL_SURVEY":
            db.rollback()
            return error_response(
                status_code=409,
                business_code=settings.constants.resource_state_conflict,
                message="Lịch khảo sát ban đầu không yêu cầu LocationCheck.",
                settings=settings,
            )
        if visit["status"] not in {"IN_PROGRESS", "PENDING_LOCATION_REVIEW"}:
            db.rollback()
            return error_response(
                status_code=409,
                business_code=settings.constants.resource_state_conflict,
                settings=settings,
            )
        if visit["review_status"] in {"APPROVED", "OVERRIDDEN", "REJECTED", "NOT_REQUIRED"}:
            db.rollback()
            return error_response(
                status_code=409,
                business_code=settings.constants.resource_state_conflict,
                message="LocationCheck đã được quyết định hoặc tự công nhận.",
                settings=settings,
            )
        distance: float | None = None
        if (
            payload.latitude is not None
            and payload.longitude is not None
            and visit["target_latitude"] is not None
            and visit["target_longitude"] is not None
        ):
            distance = distance_meters(
                payload.latitude,
                payload.longitude,
                float(visit["target_latitude"]),
                float(visit["target_longitude"]),
            )
        accepted = (
            distance is not None
            and distance <= settings.constants.gps_max_distance_meters
            and payload.accuracy_meters is not None
            and payload.accuracy_meters <= settings.constants.gps_max_distance_meters
        )
        gps_status = (
            "WITHIN_RANGE"
            if accepted
            else ("OUT_OF_RANGE" if payload.latitude is not None else "MISSING")
        )
        review_status = "APPROVED" if accepted else "PENDING"
        check = query_one(
            db,
            query.SQL_02,
            {
                "site_visit_id": site_visit_id,
                "latitude": payload.latitude,
                "longitude": payload.longitude,
                "captured_at": payload.captured_at,
                "accuracy_meters": payload.accuracy_meters,
                "unavailable_reason": payload.gps_unavailable_reason,
                "technician_confirmed": payload.technician_confirmed_unavailable,
                "distance": distance,
                "target_latitude": visit["target_latitude"],
                "target_longitude": visit["target_longitude"],
                "review_status": review_status,
                "accepted": accepted,
            },
        )
        if check is None:
            raise RuntimeError("Không ghi được LocationCheck.")
        condition = query_one(
            db,
            query.SQL_03,
            {"site_visit_id": site_visit_id},
        )
        status = (
            "COMPLETED"
            if accepted and condition is not None
            else ("IN_PROGRESS" if accepted else "PENDING_LOCATION_REVIEW")
        )
        execute_query(
            db,
            query.SQL_04,
            {
                "gps_status": gps_status,
                "distance": distance,
                "review_status": review_status,
                "confirmed": payload.technician_confirmed_unavailable,
                "accepted": accepted,
                "status": status,
                "site_visit_id": site_visit_id,
            },
        )
        if key is None:
            raise RuntimeError("Thiếu idempotency key sau validation.")
        result = {
            "locationCheckId": check["locationCheckId"],
            "siteVisitId": site_visit_id,
            "capturedAt": check["capturedAt"],
            "latitude": check["latitude"],
            "longitude": check["longitude"],
            "accuracyMeters": check["accuracyMeters"],
            "targetLatitude": check["targetLatitude"],
            "targetLongitude": check["targetLongitude"],
            "distanceMeters": round(float(check["distanceMeters"]))
            if check["distanceMeters"] is not None
            else None,
            "technicianConfirmedUnavailable": check["technicianConfirmedUnavailable"],
            "reviewStatus": check["reviewStatus"],
            "reviewedAt": check["reviewedAt"],
            "reviewReason": None,
        }
        if review_status == "PENDING":
            execute_query(
                db,
                query.SQL_05,
                {"site_visit_id": site_visit_id},
            )
        _audit_engineer(
            db,
            principal.user_id,
            "SITE_VISIT_LOCATION_RECORDED",
            "LOCATION_CHECK",
            check["locationCheckId"],
        )
        _command_complete(
            db,
            principal.user_id,
            "engineer.create_location_check",
            key,
            None,
            settings.constants.created,
            result,
            201,
        )
        db.commit()
        return success_response(
            business_code=settings.constants.created, data=result, settings=settings
        )
    except IntegrityError:
        db.rollback()
        return error_response(
            status_code=409, business_code=settings.constants.resource_conflict, settings=settings
        )
    except Exception:
        db.rollback()
        raise
