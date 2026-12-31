"""Điều phối API quy trình kỹ thuật."""

from typing import Annotated, Literal
from uuid import UUID

from fastapi import HTTPException, Path, Request

from app.core.database import execute_query, query_one
from app.core.responses import ApiResponse, success_response
from app.modules.commercial.shared import (
    ensure_payment_request,
)
from app.modules.qt_kt_workflow.api_wf12_decide_workflow_form import query
from app.modules.qt_kt_workflow.models import FormDecision
from app.modules.qt_kt_workflow.shared import (
    DB,
    Principal,
    _form,
    _load_workflow,
    _record_event,
    _require_responsibility,
)


# TP Kỹ thuật duyệt biểu mẫu hoặc yêu cầu sửa có lý do.
def decide_workflow_form(
    site_id: Annotated[UUID, Path()],
    form_code: Literal[
        "BM-01",
        "BM-02",
        "BM-03",
        "BM-04",
        "BM-05",
        "BM-06",
        "BM-07",
        "BM-08",
        "BM-09",
        "BM-10",
        "BM-11",
    ],
    payload: FormDecision,
    principal: Principal,
    db: DB,
    request: Request,
    sequence_number: int = 1,
) -> ApiResponse:
    workflow = _load_workflow(db, site_id, principal, lock=True)
    _require_responsibility(db, principal.user_id, "TECHNICAL_MANAGER")
    if payload.decision == "REQUEST_CHANGES" and not (payload.reason or "").strip():
        raise HTTPException(status_code=422, detail="Cần nêu lý do yêu cầu sửa.")
    status = "APPROVED" if payload.decision == "APPROVE" else "CHANGES_REQUESTED"
    result = query_one(
        db,
        query.UPDATE_SITE_WORKFLOW_FORMS_01,
        {
            "site": site_id,
            "code": form_code,
            "sequence": sequence_number,
            "status": status,
            "actor": principal.user_id,
            "reason": (payload.reason or "").strip() or None,
        },
    )
    if result is None:
        raise HTTPException(status_code=409, detail="Không có phiên bản đã gửi để quyết định.")
    _record_event(
        db,
        site_id,
        principal,
        "FORM_DECIDED",
        entity_id=result["id"],
        details={"formCode": form_code, "decision": payload.decision, "reason": payload.reason},
    )
    if form_code == "BM-05" and payload.decision == "APPROVE":
        execute_query(
            db,
            query.UPDATE_SITE_WORKFLOWS_02,
            {"site": site_id, "actor": principal.user_id},
        )
        if workflow["contractId"] is not None:
            ensure_payment_request(
                db,
                workflow["contractId"],
                "PRODUCTION",
                site_id=site_id,
                actor_id=principal.user_id,
            )
    if form_code == "BM-09" and payload.decision == "APPROVE" and workflow["contractId"]:
        form = _form(db, site_id, "BM-09")
        form_payload = form["payload"] if form else {}
        if (
            form_payload.get("inspectionPassed") is True
            and form_payload.get("customerHandoverComplete") is True
        ):
            ensure_payment_request(
                db,
                workflow["contractId"],
                "HANDOVER",
                site_id=site_id,
                actor_id=principal.user_id,
            )
    db.commit()
    return success_response(
        data={"formId": result["id"], "status": status}, settings=request.app.state.settings
    )
