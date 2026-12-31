"""Điều phối API quy trình kỹ thuật."""

from datetime import UTC
from typing import Annotated
from uuid import UUID

from fastapi import HTTPException, Path, Request

from app.core.database import query_one
from app.core.responses import ApiResponse, success_response
from app.modules.qt_kt_workflow.api_wf18_accept_site_for_maintenance import query
from app.modules.qt_kt_workflow.models import MaintenanceAcceptance
from app.modules.qt_kt_workflow.shared import (
    DB,
    Principal,
    _load_workflow,
    _record_event,
    _require_responsibility,
)


# Phòng Bảo trì xác nhận đã tiếp nhận trước khi Kỹ thuật kết thúc bước 15.
def accept_site_for_maintenance(
    site_id: Annotated[UUID, Path()],
    payload: MaintenanceAcceptance,
    principal: Principal,
    db: DB,
    request: Request,
) -> ApiResponse:
    _load_workflow(db, site_id, principal, lock=True)
    _require_responsibility(db, principal.user_id, "MAINTENANCE")
    result = query_one(
        db,
        query.UPDATE_SITE_WORKFLOWS_01,
        {
            "site": site_id,
            "accepted": payload.acceptedAt.astimezone(UTC),
            "actor": principal.user_id,
        },
    )
    if result is None:
        raise HTTPException(status_code=409, detail="Công trình chưa ở bước chuyển bảo trì.")
    _record_event(
        db,
        site_id,
        principal,
        "FORM_DECIDED",
        step=15,
        details={"maintenanceAccepted": True, "notes": payload.notes},
    )
    db.commit()
    return success_response(data={"accepted": True}, settings=request.app.state.settings)
