"""Điều phối API nghiệp vụ kỹ thuật."""

import json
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
from app.modules.engineer.api_en14_upsert_site_condition import query
from app.modules.engineer.models import SiteConditionCreate
from app.modules.engineer.shared_commands import _active_assignment, _audit_engineer, _begin_command
from app.utils.authorization import AuthenticatedPrincipal, get_active_technician


# Ghi phiên bản hiện trạng và hoàn tất SiteVisit khi vị trí đã được chấp nhận.
def upsert_site_condition(
    site_visit_id: Annotated[UUID, Path(alias="siteVisitId")],
    payload: SiteConditionCreate,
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
        "engineer.upsert_site_condition",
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
        if visit["status"] not in {"IN_PROGRESS", "PENDING_LOCATION_REVIEW"}:
            db.rollback()
            return error_response(
                status_code=409,
                business_code=settings.constants.resource_state_conflict,
                settings=settings,
            )
        measurements = [item.model_dump(mode="json") for item in payload.measurements]
        current = query_one(
            db,
            query.SQL_02,
            {"site_visit_id": site_visit_id},
        )
        if current is None:
            condition = query_one(
                db,
                query.SQL_03,
                {
                    "site_visit_id": site_visit_id,
                    "project_id": visit["project_id"],
                    "site_id": visit["site_id"],
                    "technician_id": principal.user_id,
                    "measurements": json.dumps(measurements, ensure_ascii=False),
                    "notes": payload.condition_notes,
                },
            )
        else:
            condition = query_one(
                db,
                query.SQL_04,
                {
                    "condition_id": current["id"],
                    "measurements": json.dumps(measurements, ensure_ascii=False),
                    "notes": payload.condition_notes,
                },
            )
        if condition is None:
            raise RuntimeError("Không lưu được hiện trạng.")
        version = query_one(
            db,
            query.SQL_05,
            {
                "condition_id": condition["conditionId"],
                "measurements": json.dumps(measurements, ensure_ascii=False),
                "notes": payload.condition_notes,
                "actor_id": principal.user_id,
            },
        )
        accepted = visit["purpose"] == "INITIAL_SURVEY" or visit["review_status"] in {
            "APPROVED",
            "OVERRIDDEN",
        }
        new_status = "COMPLETED" if accepted else "PENDING_LOCATION_REVIEW"
        execute_query(
            db,
            query.SQL_06,
            {"status": new_status, "recognized": accepted, "site_visit_id": site_visit_id},
        )
        if accepted and visit["purpose"] == "INITIAL_SURVEY":
            execute_query(
                db,
                query.SQL_07,
                {"project": visit["project_id"]},
            )
        result = {
            **condition,
            "siteVisitId": site_visit_id,
            "measurements": measurements,
            "conditionNotes": payload.condition_notes,
            "version": version["version_number"] if version else 1,
        }
        _audit_engineer(
            db,
            principal.user_id,
            "SITE_CONDITION_RECORDED",
            "SITE_CONDITION",
            condition["conditionId"],
        )
        if key is None:
            raise RuntimeError("Thiếu idempotency key sau validation.")
        business_code = (
            settings.constants.construction_condition_created
            if current is None
            else settings.constants.success
        )
        response_status = 201 if current is None else 200
        _command_complete(
            db,
            principal.user_id,
            "engineer.upsert_site_condition",
            key,
            None,
            business_code,
            result,
            response_status,
        )
        db.commit()
        success = success_response(business_code=business_code, data=result, settings=settings)
        return JSONResponse(status_code=201, content=success) if current is None else success
    except IntegrityError:
        db.rollback()
        return error_response(
            status_code=409, business_code=settings.constants.resource_conflict, settings=settings
        )
    except Exception:
        db.rollback()
        raise
