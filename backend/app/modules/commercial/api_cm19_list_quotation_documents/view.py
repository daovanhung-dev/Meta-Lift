"""Điều phối API hồ sơ thương mại."""

from uuid import UUID

from fastapi import HTTPException

from app.core.database import query_many, query_one
from app.core.responses import ApiResponse, success_response
from app.modules.commercial.api_cm19_list_quotation_documents import query
from app.modules.commercial.shared import (
    DB,
    Principal,
)


# Liệt kê hồ sơ tài liệu liên quan đến báo giá Sale đang phụ trách.
def list_quotation_documents(quotation_id: UUID, principal: Principal, db: DB) -> ApiResponse:
    quote = query_one(
        db,
        query.SELECT_COMMERCIAL_QUOTATIONS_01,
        {"id": quotation_id},
    )
    if quote is None:
        raise HTTPException(status_code=404, detail="Không tìm thấy báo giá.")
    if not (principal.role == "ADMIN" and principal.admin_scope == "GLOBAL") and not (
        principal.role == "SALE" and quote["sale_id"] == principal.user_id
    ):
        raise HTTPException(status_code=403, detail="Không có quyền xem tài liệu báo giá.")
    rows = query_many(
        db,
        query.SELECT_COMMERCIAL_DOCUMENTS_02,
        {"id": quotation_id},
    )
    return success_response(data=rows)
