"""Điều phối API hồ sơ thương mại."""

from uuid import UUID

from fastapi import HTTPException, Request

from app.core.database import query_one
from app.core.responses import ApiResponse, success_response
from app.modules.commercial.api_cm17_decide_quotation import query
from app.modules.commercial.models import QuotationDecision
from app.modules.commercial.shared import DB, Admin, _queue_document, _quotation_snapshot


# Ghi quyết định Admin và tạo tác vụ dựng bản báo giá đã duyệt.
def decide_quotation(
    quotation_id: UUID,
    payload: QuotationDecision,
    principal: Admin,
    db: DB,
    request: Request,
) -> ApiResponse:
    if principal.admin_scope != "GLOBAL":
        raise HTTPException(status_code=403, detail="Chỉ Admin toàn hệ thống được duyệt báo giá.")
    status = {"APPROVE": "APPROVED", "REQUEST_CHANGES": "NEEDS_CHANGES", "REJECT": "REJECTED"}[
        payload.decision
    ]
    row = query_one(
        db,
        query.UPDATE_COMMERCIAL_QUOTATIONS_01,
        {
            "id": quotation_id,
            "status": status,
            "reason": (payload.reason or "").strip() or None,
            "actor": principal.user_id,
        },
    )
    if row is None:
        raise HTTPException(status_code=409, detail="Báo giá không còn chờ duyệt.")
    if status == "APPROVED":
        _queue_document(
            db,
            document_type="QUOTATION",
            parent_type="QUOTATION",
            parent_id=quotation_id,
            actor_id=principal.user_id,
            snapshot=_quotation_snapshot(db, quotation_id),
        )
    db.commit()
    return success_response(data=row, settings=request.app.state.settings)
