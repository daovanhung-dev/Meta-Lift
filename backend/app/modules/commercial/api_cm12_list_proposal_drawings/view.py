"""Điều phối API hồ sơ thương mại."""

from uuid import UUID

from fastapi import HTTPException

from app.core.database import query_many, query_one
from app.core.responses import ApiResponse, success_response
from app.modules.commercial.api_cm12_list_proposal_drawings import query
from app.modules.commercial.shared import (
    DB,
    Sale,
)


# Liệt kê các phiên bản bản vẽ của phương án.
def list_proposal_drawings(proposal_id: UUID, principal: Sale, db: DB) -> ApiResponse:
    proposal = query_one(
        db,
        query.SELECT_LIFT_PROPOSALS_01,
        {"id": proposal_id, "sale": principal.user_id},
    )
    if proposal is None:
        raise HTTPException(status_code=404, detail="Không tìm thấy phương án.")
    rows = query_many(
        db,
        query.SELECT_COMMERCIAL_DOCUMENTS_02,
        {"id": proposal_id},
    )
    return success_response(data=rows)
