"""Điều phối API hồ sơ thương mại."""

from fastapi import HTTPException

from app.core.database import query_many
from app.core.responses import ApiResponse, success_response
from app.modules.commercial.api_cm02_list_price_books import query
from app.modules.commercial.shared import (
    DB,
    Admin,
)


# Liệt kê bảng giá có phiên bản mới nhất trước.
def list_price_books(principal: Admin, db: DB) -> ApiResponse:
    if principal.admin_scope != "GLOBAL":
        raise HTTPException(status_code=403, detail="Chỉ Admin toàn hệ thống được xem bảng giá.")
    rows = query_many(
        db,
        query.SELECT_COMMERCIAL_PRICE_BOOKS_01,
        {},
    )
    return success_response(data=rows)
