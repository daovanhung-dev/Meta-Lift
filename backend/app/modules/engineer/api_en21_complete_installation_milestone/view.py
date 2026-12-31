"""Điều phối API nghiệp vụ kỹ thuật."""

from typing import Annotated
from uuid import UUID

from fastapi import Depends, Header, Path, Request
from fastapi.responses import JSONResponse
from sqlalchemy.orm import Session

from app.core.database import get_db, query_many, query_one
from app.core.responses import ApiResponse, error_response, success_response
from app.modules.admin.shared import (
    _command_complete,
)
from app.modules.engineer.api_en21_complete_installation_milestone import query
from app.modules.engineer.shared_commands import (
    _active_assignment,
    _audit_engineer,
    _begin_command,
)
from app.utils.authorization import AuthenticatedPrincipal, get_active_technician


# Chốt milestone chỉ khi tất cả item bắt buộc và áp dụng đã hoàn thành.
def complete_installation_milestone(
    milestone_id: Annotated[UUID, Path(alias="milestoneId")],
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
        "engineer.complete_installation_milestone",
        idempotency_key,
        {"milestoneId": str(milestone_id)},
    )
    if replay is not None:
        return replay
    try:
        milestone = query_one(
            db,
            query.SQL_01,
            {"milestone_id": milestone_id},
        )
        if milestone is None:
            db.rollback()
            return error_response(status_code=404, settings=settings)
        if _active_assignment(db, milestone["project_id"], principal.user_id) is None:
            db.rollback()
            return error_response(
                status_code=403,
                business_code=settings.constants.admin_scope_denied,
                settings=settings,
            )
        if milestone["plan_completed_at"] is not None:
            db.rollback()
            return error_response(
                status_code=409,
                business_code=settings.constants.resource_state_conflict,
                settings=settings,
            )
        if milestone["template_milestone_id"] is None:
            db.rollback()
            return error_response(
                status_code=409,
                business_code=settings.constants.installation_checklist_not_configured,
                message="Milestone chưa được gắn checklist template hợp lệ.",
                settings=settings,
            )
        incomplete = query_one(
            db,
            query.SQL_02,
            {"milestone_id": milestone_id},
        )
        if incomplete and int(incomplete["total"]) > 0:
            db.rollback()
            return error_response(
                status_code=409,
                business_code=settings.constants.installation_checklist_items_incomplete,
                message="Còn checklist item bắt buộc chưa hoàn thành.",
                settings=settings,
            )
        completed = query_one(
            db,
            query.SQL_03,
            {"milestone_id": milestone_id, "actor_id": principal.user_id},
        )
        if completed is None or key is None:
            raise RuntimeError("Không chốt được milestone.")
        completed["siteId"] = milestone["site_id"]
        completed["scopeLabel"] = milestone["scope_label"]
        completed["required"] = milestone["required"]
        completed["checklistItems"] = query_many(
            db,
            query.SQL_04,
            {"milestone_id": milestone_id},
        )
        _audit_engineer(
            db,
            principal.user_id,
            "INSTALLATION_MILESTONE_COMPLETED",
            "INSTALLATION_MILESTONE",
            completed["milestoneId"],
        )
        _command_complete(
            db,
            principal.user_id,
            "engineer.complete_installation_milestone",
            key,
            None,
            settings.constants.installation_milestone_completed,
            completed,
            200,
        )
        db.commit()
        return success_response(
            business_code=settings.constants.installation_milestone_completed,
            data=completed,
            settings=settings,
        )
    except Exception:
        db.rollback()
        raise
