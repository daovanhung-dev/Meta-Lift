"""Điều phối API hồ sơ thương mại."""

from uuid import UUID

from fastapi import HTTPException

from app.core.database import query_one
from app.core.responses import ApiResponse, success_response
from app.modules.commercial.api_cm08_create_proposal import query
from app.modules.commercial.models import ProposalInput
from app.modules.commercial.shared import (
    DB,
    Sale,
    _missing_dimension_fields,
    _queue_document,
    _require_lead_owner,
)


# Tạo phương án thang máy có nhiều cấu hình độc lập cho một Lead.
def create_proposal(lead_id: UUID, payload: ProposalInput, principal: Sale, db: DB) -> ApiResponse:
    lead = _require_lead_owner(db, lead_id, principal.user_id)
    missing_dimensions = _missing_dimension_fields(payload.lifts)
    version = query_one(
        db,
        query.SELECT_LIFT_PROPOSALS_01,
        {"lead": lead_id},
    )
    if version is None:
        raise HTTPException(status_code=500, detail="Không tạo được phiên bản phương án.")
    proposal = query_one(
        db,
        query.INSERT_LIFT_PROPOSALS_02,
        {
            "lead": lead_id,
            "sale": principal.user_id,
            "version": version["version"],
            "payload": payload.model_dump_json(),
        },
    )
    if proposal is None:
        raise HTTPException(status_code=500, detail="Không tạo được phương án.")
    drawing = None
    if not missing_dimensions:
        drawing = _queue_document(
            db,
            document_type="DRAWING",
            parent_type="PROPOSAL",
            parent_id=proposal["id"],
            actor_id=principal.user_id,
            snapshot={
                "documentNumber": f"PA-{str(proposal['id'])[:8].upper()}-V{proposal['version']}",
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
        "Đã lưu nháp phương án; cần bổ sung đủ kích thước PIT, giếng thang và OH để dựng bản vẽ."
        if missing_dimensions
        else "Đã lưu phương án và xếp hàng dựng bản vẽ sơ bộ."
    )
    return success_response(
        message=notice,
        data={
            **proposal,
            "customer": lead,
            "proposal": payload.model_dump(),
            "drawing": drawing,
            "isDraftOnly": bool(missing_dimensions),
            "missingDimensions": missing_dimensions,
        },
    )
