"""Điều phối API hồ sơ thương mại."""

from datetime import UTC, datetime
from uuid import UUID

from fastapi import HTTPException, Request

from app.core.database import query_one
from app.core.responses import ApiResponse, success_response
from app.modules.commercial.api_cm14_submit_quotation import query
from app.modules.commercial.shared import (
    DB,
    Sale,
)


# Trình báo giá để Admin kiểm tra phiên bản và chiết khấu.
def submit_quotation(quotation_id: UUID, principal: Sale, db: DB, request: Request) -> ApiResponse:
    row = query_one(
        db,
        query.UPDATE_COMMERCIAL_QUOTATIONS_01,
        {"id": quotation_id, "sale": principal.user_id, "today": datetime.now(UTC).date()},
    )
    if row is None:
        raise HTTPException(
            status_code=409, detail="Báo giá không còn ở trạng thái có thể trình duyệt."
        )
    db.commit()
    return success_response(data=row, settings=request.app.state.settings)
