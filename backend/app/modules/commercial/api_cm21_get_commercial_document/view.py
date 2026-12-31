"""Điều phối API hồ sơ thương mại."""

from uuid import UUID

from fastapi import HTTPException

from app.core.database import query_one
from app.core.responses import ApiResponse, success_response
from app.modules.commercial.api_cm21_get_commercial_document import query
from app.modules.commercial.shared import (
    DB,
    Principal,
)


# Đọc trạng thái tài liệu của Sale hoặc Admin được phép.
def get_commercial_document(document_id: UUID, principal: Principal, db: DB) -> ApiResponse:
    row = query_one(
        db,
        query.SELECT_COMMERCIAL_DOCUMENTS_01,
        {"id": document_id},
    )
    if row is None:
        raise HTTPException(status_code=404, detail="Không tìm thấy tài liệu.")
    if not (principal.role == "ADMIN" and principal.admin_scope == "GLOBAL") and not (
        principal.role == "SALE" and row["saleId"] == principal.user_id
    ):
        raise HTTPException(status_code=403, detail="Không có quyền xem tài liệu.")
    return success_response(data=row)
