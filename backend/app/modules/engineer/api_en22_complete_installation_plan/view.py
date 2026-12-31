"""Điều phối API nghiệp vụ kỹ thuật."""

from typing import Annotated
from uuid import UUID

from fastapi import Depends, Header, Path, Request
from fastapi.responses import JSONResponse
from sqlalchemy.orm import Session

from app.core.database import execute_query, get_db, query_one
from app.core.responses import ApiResponse, error_response, success_response
from app.modules.admin.shared import (
    _command_complete,
)
from app.modules.engineer.api_en22_complete_installation_plan import query
from app.modules.engineer.shared_commands import (
    _active_assignment,
    _audit_engineer,
    _begin_command,
)
from app.utils.authorization import AuthenticatedPrincipal, get_active_technician


# Chốt plan và Project sau khi toàn bộ milestone bắt buộc hoàn thành.
def complete_installation_plan(
    plan_id: Annotated[UUID, Path(alias="installationPlanId")],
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
        "engineer.complete_installation_plan",
        idempotency_key,
        {"installationPlanId": str(plan_id)},
    )
    if replay is not None:
        return replay
    try:
        plan = query_one(
            db,
            query.SQL_01,
            {"plan_id": plan_id},
        )
        if plan is None:
            db.rollback()
            return error_response(status_code=404, settings=settings)
        if _active_assignment(db, plan["project_id"], principal.user_id) is None:
            db.rollback()
            return error_response(
                status_code=403,
                business_code=settings.constants.admin_scope_denied,
                settings=settings,
            )
        if plan["completed_at"] is not None:
            db.rollback()
            return error_response(
                status_code=409,
                business_code=settings.constants.resource_state_conflict,
                settings=settings,
            )
        incomplete = query_one(
            db,
            query.SQL_02,
            {"plan_id": plan_id},
        )
        if incomplete and int(incomplete["total"]) > 0:
            db.rollback()
            return error_response(
                status_code=409,
                business_code=settings.constants.installation_milestones_incomplete,
                message="Còn milestone bắt buộc chưa hoàn thành.",
                settings=settings,
            )
        completed = query_one(
            db,
            query.SQL_03,
            {"plan_id": plan_id, "completed_by": principal.user_id},
        )
        execute_query(
            db,
            query.SQL_04,
            {"project_id": plan["project_id"]},
        )
        if completed is None or key is None:
            raise RuntimeError("Không chốt được InstallationPlan.")
        _audit_engineer(
            db,
            principal.user_id,
            "INSTALLATION_PLAN_COMPLETED",
            "INSTALLATION_PLAN",
            completed["installationPlanId"],
        )
        _command_complete(
            db,
            principal.user_id,
            "engineer.complete_installation_plan",
            key,
            None,
            settings.constants.installation_completed,
            completed,
            200,
        )
        db.commit()
        return success_response(
            business_code=settings.constants.installation_completed,
            data=completed,
            settings=settings,
        )
    except Exception:
        db.rollback()
        raise
