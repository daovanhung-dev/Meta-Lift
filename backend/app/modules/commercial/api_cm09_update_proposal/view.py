"""Điều phối API hồ sơ thương mại."""

from uuid import UUID

from fastapi import HTTPException

from app.core.database import query_one
from app.core.responses import ApiResponse, success_response
from app.modules.commercial.api_cm09_update_proposal import query
from app.modules.commercial.models import ProposalInput
from app.modules.commercial.shared import (
    DB,
    Sale,
    _missing_dimension_fields,
    _queue_document,
    _require_lead_owner,
)


# Cập nhật phương án nháp để bổ sung kích thước còn thiếu và dựng bản vẽ sơ bộ.
def update_proposal(
    proposal_id: UUID,
    payload: ProposalInput,
    principal: Sale,
    db: DB,
) -> ApiResponse:
    proposal = query_one(
        db,
        query.SELECT_LIFT_PROPOSALS_01,
        {"id": proposal_id, "sale": principal.user_id},
    )
    if proposal is None:
        raise HTTPException(status_code=404, detail="Không tìm thấy phương án.")
    locked_quote = query_one(
        db,
        query.SELECT_COMMERCIAL_QUOTATIONS_02,
        {"id": proposal_id},
    )
    if locked_quote is not None:
        raise HTTPException(
            status_code=409,
            detail="Phương án đã gắn báo giá trình duyệt hoặc đã duyệt, không thể sửa.",
        )
    lead = _require_lead_owner(db, UUID(str(proposal["leadId"])), principal.user_id)
    missing_dimensions = _missing_dimension_fields(payload.lifts)
    updated = query_one(
        db,
        query.UPDATE_LIFT_PROPOSALS_03,
        {"id": proposal_id, "payload": payload.model_dump_json()},
    )
    if updated is None:
        raise HTTPException(status_code=500, detail="Không cập nhật được phương án.")
    drawing = None
    if not missing_dimensions:
        drawing = _queue_document(
            db,
            document_type="DRAWING",
            parent_type="PROPOSAL",
            parent_id=proposal_id,
            actor_id=principal.user_id,
            snapshot={
                "documentNumber": f"PA-{str(proposal_id)[:8].upper()}-V{updated['version']}",
                "customerName": lead["fullName"],
                "customerPhone": lead["phone"],
                "customerAddress": lead["address"],
                "siteAddress": payload.siteAddress,
                "houseType": payload.houseType,
                "lifts": [lift.model_dump(mode="json") for lift in payload.lifts],
                "draftNotice": "BẢN VẼ SƠ BỘ — KHÔNG DÙNG ĐỂ THI CÔNG",
            },
        )
    db.commit()
    notice = (
        "Đã cập nhật nháp phương án; vẫn còn thiếu kích thước để dựng bản vẽ."
        if missing_dimensions
        else "Đã bổ sung đủ kích thước và xếp hàng dựng bản vẽ sơ bộ."
    )
    return success_response(
        message=notice,
        data={
            **updated,
            "customer": lead,
            "proposal": payload.model_dump(),
            "drawing": drawing,
            "isDraftOnly": bool(missing_dimensions),
            "missingDimensions": missing_dimensions,
        },
    )
