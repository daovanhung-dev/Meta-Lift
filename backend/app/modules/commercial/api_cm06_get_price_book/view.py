"""Điều phối API hồ sơ thương mại."""

from uuid import UUID

from fastapi import HTTPException

from app.core.responses import ApiResponse, success_response
from app.modules.commercial.shared import (
    DB,
    Admin,
    _price_book_detail,
)


# Đọc đầy đủ một phiên bản bảng giá.
def get_price_book(price_book_id: UUID, principal: Admin, db: DB) -> ApiResponse:
    if principal.admin_scope != "GLOBAL":
        raise HTTPException(status_code=403, detail="Chỉ Admin toàn hệ thống được xem bảng giá.")
    detail = _price_book_detail(db, price_book_id)
    if detail is None:
        raise HTTPException(status_code=404, detail="Không tìm thấy bảng giá.")
    return success_response(data=detail)
