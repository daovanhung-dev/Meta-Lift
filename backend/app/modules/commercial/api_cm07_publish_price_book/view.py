"""Điều phối API hồ sơ thương mại."""

from datetime import UTC, datetime
from uuid import UUID

from fastapi import HTTPException

from app.core.database import execute_query, query_one
from app.core.responses import ApiResponse, success_response
from app.modules.commercial.api_cm07_publish_price_book import query
from app.modules.commercial.shared import (
    DB,
    Admin,
    _price_book_detail,
)


# Kích hoạt bảng giá và ngừng áp dụng bảng giá hiện hành trong một transaction.
def publish_price_book(price_book_id: UUID, principal: Admin, db: DB) -> ApiResponse:
    if principal.admin_scope != "GLOBAL":
        raise HTTPException(
            status_code=403, detail="Chỉ Admin toàn hệ thống được kích hoạt bảng giá."
        )
    row = query_one(
        db,
        query.SELECT_COMMERCIAL_PRICE_BOOKS_01,
        {"id": price_book_id},
    )
    if row is None:
        raise HTTPException(status_code=404, detail="Không tìm thấy bảng giá.")
    today = datetime.now(UTC).date()
    if row["valid_from"] > today or (row["valid_until"] is not None and row["valid_until"] < today):
        raise HTTPException(status_code=409, detail="Bảng giá chưa hoặc đã hết thời hạn áp dụng.")
    if not query_one(
        db,
        query.SELECT_COMMERCIAL_PRICE_ITEMS_02,
        {"id": price_book_id},
    ):
        raise HTTPException(status_code=409, detail="Bảng giá chưa có dòng giá.")
    execute_query(
        db,
        query.UPDATE_COMMERCIAL_PRICE_BOOKS_03,
        {"id": price_book_id},
    )
    updated = query_one(
        db,
        query.UPDATE_COMMERCIAL_PRICE_BOOKS_04,
        {"id": price_book_id, "actor": principal.user_id},
    )
    if updated is None:
        raise HTTPException(status_code=500, detail="Không kích hoạt được bảng giá.")
    db.commit()
    return success_response(data=_price_book_detail(db, updated["id"]))
