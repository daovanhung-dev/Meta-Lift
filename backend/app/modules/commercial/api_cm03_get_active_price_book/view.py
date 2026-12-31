"""Điều phối API hồ sơ thương mại."""

from datetime import UTC, datetime

from app.core.database import query_one
from app.core.responses import ApiResponse, success_response
from app.modules.commercial.api_cm03_get_active_price_book import query
from app.modules.commercial.shared import (
    DB,
    Sale,
    _price_book_detail,
)


# Sale chỉ đọc bảng giá đang hiệu lực để lập phương án thương mại.
def get_active_price_book(principal: Sale, db: DB) -> ApiResponse:
    book = query_one(
        db,
        query.SELECT_COMMERCIAL_PRICE_BOOKS_01,
        {"today": datetime.now(UTC).date()},
    )
    if book is None:
        return success_response(data=None)
    return success_response(data=_price_book_detail(db, book["id"]))
