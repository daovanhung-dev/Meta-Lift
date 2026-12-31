"""Điều phối API hồ sơ thương mại."""

from uuid import UUID

from fastapi import HTTPException

from app.core.database import query_many, query_one
from app.core.responses import ApiResponse, success_response
from app.modules.commercial.api_cm11_get_proposal import query
from app.modules.commercial.shared import (
    DB,
    Sale,
)


# Xem phương án cùng các báo giá liên quan.
def get_proposal(proposal_id: UUID, principal: Sale, db: DB) -> ApiResponse:
    row = query_one(
        db,
        query.SELECT_LIFT_PROPOSALS_01,
        {"id": proposal_id, "sale": principal.user_id},
    )
    if row is None:
        raise HTTPException(status_code=404, detail="Không tìm thấy phương án.")
    quotes = query_many(
        db,
        query.SELECT_COMMERCIAL_QUOTATIONS_02,
        {"id": proposal_id},
    )
    return success_response(data={"proposal": row, "quotations": quotes})
