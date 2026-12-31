"""Điều phối API quy trình kỹ thuật."""

import json
from datetime import UTC, datetime, timedelta
from typing import Annotated
from uuid import UUID

from fastapi import HTTPException, Path, Request

from app.core.database import query_one
from app.core.responses import ApiResponse, success_response
from app.modules.qt_kt_workflow.api_wf08_mark_workflow_task_sent import query
from app.modules.qt_kt_workflow.models import WorkflowTaskSent
from app.modules.qt_kt_workflow.shared import DB, Principal, _load_workflow, _record_event


# Lưu bằng chứng đã gửi đề nghị thanh toán hoặc đơn đặt sản xuất bên ngoài.
def mark_workflow_task_sent(
    site_id: Annotated[UUID, Path()],
    task_id: Annotated[UUID, Path()],
    payload: WorkflowTaskSent,
    principal: Principal,
    db: DB,
    request: Request,
) -> ApiResponse:
    workflow = _load_workflow(db, site_id, principal, lock=True)
    global_admin = principal.role == "ADMIN" and principal.admin_scope == "GLOBAL"
    task = query_one(
        db,
        query.SELECT_SITE_WORKFLOW_TASKS_01,
        {"task": task_id, "site": site_id},
    )
    if task is None:
        raise HTTPException(status_code=404, detail="Không tìm thấy giao việc.")
    if task["assigned_to"] != principal.user_id and not global_admin:
        raise HTTPException(status_code=403, detail="Chỉ người được giao mới xác nhận đã gửi.")
    if task["task_type"] == "PRODUCTION_ORDER" and workflow["productionApprovedAt"] is None:
        raise HTTPException(409, "Cần duyệt phiên bản BM-05 mới nhất trước khi gửi đơn.")
    if task["status"] != "ASSIGNED":
        raise HTTPException(status_code=409, detail="Giao việc đã được xử lý hoặc hủy.")
    evidence = query_one(
        db,
        query.SELECT_SITE_WORKFLOW_EVIDENCE_02,
        {"site": site_id, "refs": payload.evidenceRefs},
    )
    if evidence is None or int(evidence["total"]) != len(payload.evidenceRefs):
        raise HTTPException(
            status_code=422,
            detail="Bằng chứng gửi phải nằm trong kho của công trình này.",
        )
    sent_at = payload.sentAt.astimezone(UTC)
    tolerance = timedelta(
        seconds=request.app.state.settings.constants.client_clock_skew_tolerance_seconds
    )
    if sent_at > datetime.now(UTC) + tolerance:
        raise HTTPException(status_code=422, detail="Thời điểm gửi không được ở tương lai.")
    updated = query_one(
        db,
        query.UPDATE_SITE_WORKFLOW_TASKS_03,
        {
            "task": task_id,
            "site": site_id,
            "actor": principal.user_id,
            "sent": sent_at,
            "reference": payload.externalReference,
            "evidence": json.dumps(payload.evidenceRefs),
        },
    )
    if updated is None:
        raise HTTPException(status_code=409, detail="Giao việc vừa được cập nhật.")
    if task["payment_request_id"] is not None:
        payment_request = query_one(
            db,
            query.UPDATE_COMMERCIAL_PAYMENT_REQUESTS_04,
            {
                "id": task["payment_request_id"],
                "actor": principal.user_id,
                "sent": sent_at,
                "evidence": json.dumps(payload.evidenceRefs),
            },
        )
        if payment_request is None:
            raise HTTPException(status_code=409, detail="Đề nghị thanh toán vừa được cập nhật.")
        updated["paymentRequest"] = payment_request
    _record_event(
        db,
        site_id,
        principal,
        "TASK_SENT",
        step=task["step_number"],
        entity_id=task_id,
        details={"taskType": task["task_type"], "evidenceRefs": payload.evidenceRefs},
    )
    db.commit()
    return success_response(data=updated, settings=request.app.state.settings)
