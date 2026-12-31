"""Điều phối API hồ sơ thương mại."""

from fastapi import HTTPException

from app.core.database import execute_query, query_one
from app.core.responses import ApiResponse, success_response
from app.modules.commercial.api_cm01_create_price_book import query
from app.modules.commercial.models import PriceBookInput
from app.modules.commercial.shared import DB, Admin, _price_book_detail


# Tạo phiên bản bảng giá nháp cùng các dòng giá.
def create_price_book(payload: PriceBookInput, principal: Admin, db: DB) -> ApiResponse:
    if principal.admin_scope != "GLOBAL":
        raise HTTPException(
            status_code=403, detail="Chỉ Admin toàn hệ thống được quản lý bảng giá."
        )
    execute_query(
        db,
        query.SELECT_DATA_01,
        {"name": payload.name},
    )
    row = query_one(
        db,
        query.SELECT_COMMERCIAL_PRICE_BOOKS_02,
        {"name": payload.name},
    )
    if row is None:
        raise HTTPException(status_code=500, detail="Không tạo được phiên bản bảng giá.")
    book = query_one(
        db,
        query.INSERT_COMMERCIAL_PRICE_BOOKS_03,
        {
            "name": payload.name,
            "version": row["version"],
            "vat": payload.vatRateBasisPoints,
            "start": payload.validFrom,
            "end": payload.validUntil,
            "actor": principal.user_id,
        },
    )
    if book is None:
        raise HTTPException(status_code=500, detail="Không tạo được bảng giá.")
    for index, item in enumerate(payload.items):
        execute_query(
            db,
            query.INSERT_COMMERCIAL_PRICE_ITEMS_04,
            {
                "book": book["id"],
                "code": item.code,
                "label": item.label,
                "unit": item.unit,
                "price": item.unitPrice,
                "type": item.elevatorType,
                "cap_from": item.capacityFromKg,
                "cap_to": item.capacityToKg,
                "stops": item.baseStops,
                "stop_price": item.stopUnitPrice,
                "required": item.required,
                "sort": index,
            },
        )
    db.commit()
    detail = _price_book_detail(db, book["id"])
    return success_response(data=detail)
