"""Điều phối API quy trình kỹ thuật."""

import json
from typing import Annotated
from uuid import UUID

from fastapi import HTTPException, Path, Request

from app.core.database import query_one
from app.core.responses import ApiResponse, success_response
from app.modules.qt_kt_workflow.api_wf29_create_workflow_issue import query
from app.modules.qt_kt_workflow.models import WorkflowIssue
from app.modules.qt_kt_workflow.shared import (
    DB,
    Principal,
    _has_responsibility,
    _load_workflow,
    _record_event,
    _require_site_evidence,
)


# Ghi sổ phát sinh BM-10 với người xử lý và ngày hẹn bắt buộc.
def create_workflow_issue(
    site_id: Annotated[UUID, Path()],
    payload: WorkflowIssue,
    principal: Principal,
    db: DB,
    request: Request,
) -> ApiResponse:
    workflow = _load_workflow(db, site_id, principal)
    if workflow["legacyReviewRequired"]:
        raise HTTPException(status_code=409, detail="Đối chiếu công trình trước khi mở phát sinh.")
    if payload.stepNumber > workflow["currentStep"]:
        raise HTTPException(
            status_code=409, detail="Phát sinh không được ghi cho bước chưa bắt đầu."
        )
    if principal.role == "CUSTOMER" or (
        principal.user_id not in (workflow["technicianId"], workflow["saleId"])
        and not any(
            _has_responsibility(db, principal.user_id, r)
            for r in ("TECHNICAL_MANAGER", "MAINTENANCE")
        )
    ):
        raise HTTPException(403, "Không có quyền ghi phát sinh.")
    if payload.evidenceRefs:
        _require_site_evidence(db, site_id, payload.evidenceRefs, "PHOTO")
    result = query_one(
        db,
        query.INSERT_SITE_WORKFLOW_ISSUES_01,
        {
            "site": site_id,
            "actor": principal.user_id,
            "step": payload.stepNumber,
            "sequence": payload.sequenceNumber,
            "summary": payload.summary.strip(),
            "owner": payload.resolutionOwner.strip(),
            "due": payload.dueDate,
            "cost": payload.estimatedCost,
            "gap": payload.gapMillimeters,
            "evidence": json.dumps(payload.evidenceRefs),
        },
    )
    if result is None:
        raise HTTPException(status_code=500, detail="Không lưu được phát sinh BM-10.")
    _record_event(
        db,
        site_id,
        principal,
        "ISSUE_OPENED",
        entity_id=result["id"],
        details={"summary": payload.summary},
    )
    db.commit()
    return success_response(data=result, settings=request.app.state.settings)
