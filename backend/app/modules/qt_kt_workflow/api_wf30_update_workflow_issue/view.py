"""Điều phối API quy trình kỹ thuật."""

from typing import Annotated
from uuid import UUID

from fastapi import HTTPException, Path, Request

from app.core.database import query_one
from app.core.responses import ApiResponse, success_response
from app.modules.qt_kt_workflow.api_wf30_update_workflow_issue import query
from app.modules.qt_kt_workflow.models import WorkflowIssueUpdate
from app.modules.qt_kt_workflow.shared import (
    DB,
    Principal,
    _has_responsibility,
    _load_workflow,
    _record_event,
)


# Cập nhật BM-10 và giữ ngày hẹn, người xử lý cùng chi phí thực tế.
def update_workflow_issue(
    site_id: Annotated[UUID, Path()],
    issue_id: Annotated[UUID, Path()],
    payload: WorkflowIssueUpdate,
    principal: Principal,
    db: DB,
    request: Request,
) -> ApiResponse:
    workflow = _load_workflow(db, site_id, principal, lock=True)
    if workflow["technicianId"] != principal.user_id and not _has_responsibility(
        db, principal.user_id, "TECHNICAL_MANAGER"
    ):
        raise HTTPException(status_code=403, detail="Chỉ KT phụ trách hoặc TP KT cập nhật BM-10.")
    issue = query_one(
        db,
        query.UPDATE_SITE_WORKFLOW_ISSUES_01,
        {
            "status": payload.status,
            "owner": payload.resolutionOwner.strip(),
            "due": payload.dueDate,
            "cost": payload.actualCost,
            "issue": issue_id,
            "site": site_id,
        },
    )
    if issue is None:
        raise HTTPException(status_code=404, detail="Không tìm thấy phát sinh BM-10.")
    _record_event(
        db,
        site_id,
        principal,
        "ISSUE_UPDATED",
        entity_id=issue_id,
        details={"status": payload.status, "reason": payload.reason},
    )
    db.commit()
    return success_response(data=issue, settings=request.app.state.settings)
