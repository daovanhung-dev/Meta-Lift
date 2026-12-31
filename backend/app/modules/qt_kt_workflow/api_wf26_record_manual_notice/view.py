"""Điều phối API quy trình kỹ thuật."""

import json
from datetime import UTC, datetime, timedelta
from typing import Annotated
from uuid import UUID

from fastapi import HTTPException, Path, Request

from app.core.database import query_one
from app.core.responses import ApiResponse, success_response
from app.modules.qt_kt_workflow.api_wf26_record_manual_notice import query
from app.modules.qt_kt_workflow.models import ManualNotice
from app.modules.qt_kt_workflow.shared import (
    DB,
    Principal,
    _has_responsibility,
    _load_workflow,
    _record_event,
    _require_site_evidence,
)


# Lưu nội dung khuyến cáo đã gửi thủ công và bằng chứng thuộc nhóm nhận.
def record_manual_notice(
    site_id: Annotated[UUID, Path()],
    payload: ManualNotice,
    principal: Principal,
    db: DB,
    request: Request,
) -> ApiResponse:
    workflow = _load_workflow(db, site_id, principal)
    if principal.role not in {"SALE", "TECHNICIAN"} and not _has_responsibility(
        db, principal.user_id, "TECHNICAL_MANAGER"
    ):
        raise HTTPException(
            status_code=403, detail="Chức trách không được ghi thông báo công trình."
        )
    if payload.stepNumber > workflow["currentStep"] or payload.stepNumber > 5:
        raise HTTPException(
            status_code=409, detail="Khuyến cáo phải thuộc bước khảo sát đã bắt đầu."
        )
    if (
        workflow["technicianId"] != principal.user_id
        and workflow["saleId"] != principal.user_id
        and not _has_responsibility(db, principal.user_id, "TECHNICAL_MANAGER")
    ):
        raise HTTPException(status_code=403, detail="Không thuộc nhóm phụ trách công trình.")
    tolerance = timedelta(
        seconds=request.app.state.settings.constants.client_clock_skew_tolerance_seconds
    )
    if payload.sentAt > datetime.now(UTC) + tolerance or not payload.message.strip():
        raise HTTPException(422, "Cần nội dung và thời điểm gửi hợp lệ.")
    _require_site_evidence(db, site_id, payload.evidenceRefs, "ZALO")
    result = query_one(
        db,
        query.INSERT_SITE_WORKFLOW_NOTICES_01,
        {
            "site": site_id,
            "step": payload.stepNumber,
            "sequence": payload.sequenceNumber,
            "group": payload.recipientGroup,
            "message": payload.message.strip(),
            "sent": payload.sentAt.astimezone(UTC),
            "actor": principal.user_id,
            "evidence": json.dumps(payload.evidenceRefs),
        },
    )
    if result is None:
        raise HTTPException(status_code=500, detail="Không lưu được thông báo Zalo.")
    _record_event(
        db,
        site_id,
        principal,
        "NOTICE_RECORDED",
        step=payload.stepNumber,
        entity_id=result["id"],
        details={"recipientGroup": payload.recipientGroup},
    )
    db.commit()
    return success_response(data=result, settings=request.app.state.settings)
