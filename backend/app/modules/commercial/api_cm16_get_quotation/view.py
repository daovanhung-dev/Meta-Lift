"""Điều phối API hồ sơ thương mại."""

from uuid import UUID

from fastapi import HTTPException

from app.core.database import query_one
from app.core.responses import ApiResponse, success_response
from app.modules.commercial.api_cm16_get_quotation import query
from app.modules.commercial.shared import (
    DB,
    Principal,
)


# Đọc đầy đủ báo giá và thông tin Lead sau khi kiểm tra quyền Sale/Admin.
def get_quotation(quotation_id: UUID, principal: Principal, db: DB) -> ApiResponse:
    row = query_one(
        db,
        query.SELECT_COMMERCIAL_QUOTATIONS_01,
        {"id": quotation_id},
    )
    if row is None:
        raise HTTPException(status_code=404, detail="Không tìm thấy báo giá.")
    if not (principal.role == "ADMIN" and principal.admin_scope == "GLOBAL") and (
        principal.role != "SALE" or row["saleId"] != principal.user_id
    ):
        raise HTTPException(status_code=403, detail="Không có quyền xem báo giá.")
    return success_response(data=row)
