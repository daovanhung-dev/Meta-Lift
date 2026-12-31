"""Điều phối API quy trình kỹ thuật."""

from typing import Annotated
from uuid import UUID

from fastapi import HTTPException, Path, Request

from app.core.database import query_one
from app.core.responses import ApiResponse, success_response
from app.modules.qt_kt_workflow.api_wf15_decide_maintenance_template import query
from app.modules.qt_kt_workflow.models import MaintenanceTemplateDecision
from app.modules.qt_kt_workflow.shared import DB, Principal, _require_responsibility


# TP Kỹ thuật duyệt một mẫu BM-11 bất biến hoặc loại khỏi sử dụng.
def decide_maintenance_template(
    template_id: Annotated[UUID, Path()],
    payload: MaintenanceTemplateDecision,
    principal: Principal,
    db: DB,
    request: Request,
) -> ApiResponse:
    _require_responsibility(db, principal.user_id, "TECHNICAL_MANAGER")
    template = query_one(
        db,
        query.UPDATE_SERVICE_MAINTENANCE_TEMPLATES_01,
        {
            "id": template_id,
            "status": "ACTIVE" if payload.decision == "APPROVE" else "RETIRED",
            "approved": payload.decision == "APPROVE",
            "actor": principal.user_id,
        },
    )
    if template is None:
        raise HTTPException(status_code=409, detail="Mẫu BM-11 không còn ở trạng thái nháp.")
    db.commit()
    return success_response(data=template, settings=request.app.state.settings)
