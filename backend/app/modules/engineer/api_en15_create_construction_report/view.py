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
from app.modules.engineer.api_en15_create_construction_report import query
from app.modules.engineer.models import ConstructionReportCreate
from app.modules.engineer.shared_commands import _active_assignment, _audit_engineer, _begin_command
from app.utils.authorization import AuthenticatedPrincipal, get_active_technician


# Gửi báo cáo OH bất biến sau SiteVisit hợp lệ và chuyển Project khi mọi Site đạt điều kiện.
def create_construction_report(
    site_visit_id: Annotated[UUID, Path(alias="siteVisitId")],
    payload: ConstructionReportCreate,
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
        "engineer.create_construction_report",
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
            return error_response(status_code=403, settings=settings)
        if visit["status"] != "COMPLETED" or visit["purpose"] != "CONSTRUCTION_CHECK":
            db.rollback()
            return error_response(
                status_code=409,
                business_code=settings.constants.resource_state_conflict,
                settings=settings,
            )
        condition = query_one(
            db,
            query.SQL_02,
            {"visit_id": site_visit_id},
        )
        if condition is None:
            db.rollback()
            return error_response(
                status_code=409,
                business_code=settings.constants.resource_state_conflict,
                settings=settings,
            )
        report = query_one(
            db,
            query.SQL_03,
            {
                "project_id": visit["project_id"],
                "site_id": visit["site_id"],
                "visit_id": site_visit_id,
                "oh_completed_at": payload.oh_completed_at,
                "content": payload.report_content,
                "actor_id": principal.user_id,
            },
        )
        if report is None or key is None:
            raise RuntimeError("Không tạo được báo cáo OH.")
        execute_query(
            db,
            query.SQL_04,
            {"project_id": visit["project_id"]},
        )
        _audit_engineer(
            db,
            principal.user_id,
            "CONSTRUCTION_REPORT_CREATED",
            "CONSTRUCTION_REPORT",
            report["reportId"],
        )
        _command_complete(
            db,
            principal.user_id,
            "engineer.create_construction_report",
            key,
            None,
            settings.constants.construction_report_created,
            report,
            200,
        )
        db.commit()
        return success_response(
            business_code=settings.constants.construction_report_created,
            data=report,
            settings=settings,
        )
    except IntegrityError:
        db.rollback()
        return error_response(
            status_code=409, business_code=settings.constants.resource_conflict, settings=settings
        )
    except Exception:
        db.rollback()
        raise
