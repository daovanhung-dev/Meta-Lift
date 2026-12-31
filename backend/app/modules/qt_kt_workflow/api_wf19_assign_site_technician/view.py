"""Điều phối API quy trình kỹ thuật."""

from typing import Annotated
from uuid import UUID

from fastapi import HTTPException, Path, Request

from app.core.database import execute_query, query_one
from app.core.responses import ApiResponse, success_response
from app.modules.qt_kt_workflow.api_wf19_assign_site_technician import query
from app.modules.qt_kt_workflow.models import SiteAssignment
from app.modules.qt_kt_workflow.shared import (
    DB,
    Principal,
    _confirmed_payment_total,
    _load_workflow,
    _record_event,
    _require_responsibility,
)


# Phân công kỹ thuật viên riêng cho công trình và lưu đầy đủ lịch sử bàn giao.
def assign_site_technician(
    site_id: Annotated[UUID, Path()],
    payload: SiteAssignment,
    principal: Principal,
    db: DB,
    request: Request,
) -> ApiResponse:
    workflow = _load_workflow(db, site_id, principal, lock=True)
    _require_responsibility(db, principal.user_id, "TECHNICAL_MANAGER")
    contract = query_one(
        db,
        query.SELECT_CONTRACTS_01,
        {"project": workflow["projectId"]},
    )
    if contract is None:
        raise HTTPException(status_code=409, detail="Chỉ phân công sau khi hợp đồng đã ký.")
    if _confirmed_payment_total(db, contract["id"], {"DEPOSIT"}) < 30_000_000:
        raise HTTPException(status_code=409, detail="Kế toán cần xác nhận đủ cọc 30 triệu.")
    technician = query_one(
        db,
        query.SELECT_USER_ACCOUNTS_02,
        {"id": payload.technicianId},
    )
    if technician is None:
        raise HTTPException(status_code=404, detail="Không tìm thấy Kỹ thuật viên đang hoạt động.")
    current_id = workflow["technicianId"]
    if current_id == payload.technicianId:
        raise HTTPException(status_code=409, detail="Kỹ thuật viên này đã được phân công.")
    if current_id is not None:
        if not (payload.reason or "").strip() or not (payload.handoverNotes or "").strip():
            raise HTTPException(
                status_code=422, detail="Thay người cần lý do và nội dung bàn giao."
            )
        execute_query(
            db,
            query.UPDATE_SITE_WORKFLOW_ASSIGNMENTS_03,
            {
                "site": site_id,
                "actor": principal.user_id,
                "reason": (payload.reason or "").strip(),
                "notes": (payload.handoverNotes or "").strip(),
            },
        )
    assignment = query_one(
        db,
        query.INSERT_SITE_WORKFLOW_ASSIGNMENTS_04,
        {
            "site": site_id,
            "technician": payload.technicianId,
            "actor": principal.user_id,
            "reason": (payload.reason or "").strip() or None,
        },
    )
    execute_query(
        db,
        query.UPDATE_SITE_WORKFLOWS_05,
        {"site": site_id, "technician": payload.technicianId},
    )
    _record_event(
        db,
        site_id,
        principal,
        "TECHNICIAN_REPLACED" if current_id else "TECHNICIAN_ASSIGNED",
        entity_id=assignment["id"] if assignment else None,
        details={
            "technicianId": str(payload.technicianId),
            "reason": payload.reason,
            "handoverNotes": payload.handoverNotes,
        },
    )
    db.commit()
    return success_response(
        data={
            "siteId": site_id,
            "technicianId": payload.technicianId,
            "replacedTechnicianId": current_id,
        },
        settings=request.app.state.settings,
    )
