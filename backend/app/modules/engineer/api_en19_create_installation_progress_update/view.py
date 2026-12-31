"""Điều phối API nghiệp vụ kỹ thuật."""

from typing import Annotated
from uuid import UUID

from fastapi import Depends, Header, Path, Request
from fastapi.responses import JSONResponse
from sqlalchemy.orm import Session

from app.core.database import get_db, query_one
from app.core.responses import ApiResponse, error_response, success_response
from app.modules.admin.shared import (
    _command_complete,
)
from app.modules.engineer.api_en19_create_installation_progress_update import query
from app.modules.engineer.models import InstallationProgressCreate
from app.modules.engineer.shared_commands import _active_assignment, _audit_engineer, _begin_command
from app.utils.authorization import AuthenticatedPrincipal, get_active_technician


# Ghi một dòng nhật ký tiến độ không ghi đè lịch sử trước đó.
def create_installation_progress_update(
    plan_id: Annotated[UUID, Path(alias="installationPlanId")],
    payload: InstallationProgressCreate,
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
        "engineer.create_installation_progress",
        idempotency_key,
        payload.model_dump(mode="json") | {"installationPlanId": str(plan_id)},
    )
    if replay is not None:
        return replay
    plan = query_one(
        db,
        query.SELECT_INSTALLATION_PLANS_01,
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
    update = query_one(
        db,
        query.INSERT_INSTALLATION_PROGRESS_UPDATES_02,
        {"plan_id": plan_id, "technician_id": principal.user_id, "details": payload.details},
    )
    if update is None or key is None:
        raise RuntimeError("Không lưu được ProgressUpdate.")
    _audit_engineer(
        db,
        principal.user_id,
        "INSTALLATION_PROGRESS_RECORDED",
        "INSTALLATION_PROGRESS_UPDATE",
        update["progressUpdateId"],
    )
    _command_complete(
        db,
        principal.user_id,
        "engineer.create_installation_progress",
        key,
        None,
        settings.constants.installation_progress_created,
        update,
        201,
    )
    db.commit()
    return success_response(
        business_code=settings.constants.installation_progress_created,
        data=update,
        settings=settings,
    )
