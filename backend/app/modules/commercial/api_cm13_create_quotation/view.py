"""Điều phối API hồ sơ thương mại."""

import json
from datetime import UTC, datetime
from typing import Any
from uuid import UUID

from fastapi import HTTPException, Request

from app.core.database import query_many, query_one
from app.core.responses import ApiResponse, success_response
from app.modules.commercial.api_cm13_create_quotation import query
from app.modules.commercial.models import QuotationInput
from app.modules.commercial.shared import DB, Sale, calculate_quote_totals


# Tạo báo giá từ phiên bản bảng giá đang hiệu lực và đóng băng các giá trị.
def create_quotation(
    proposal_id: UUID,
    payload: QuotationInput,
    principal: Sale,
    db: DB,
    request: Request,
) -> ApiResponse:
    proposal = query_one(
        db,
        query.SELECT_LIFT_PROPOSALS_01,
        {"id": proposal_id, "sale": principal.user_id},
    )
    if proposal is None:
        raise HTTPException(status_code=404, detail="Không tìm thấy phương án.")
    if payload.validUntil < datetime.now(UTC).date():
        raise HTTPException(status_code=422, detail="Ngày hết hạn báo giá đã qua.")
    book = query_one(
        db,
        query.SELECT_COMMERCIAL_PRICE_BOOKS_02,
        {"today": datetime.now(UTC).date()},
    )
    if book is None:
        raise HTTPException(status_code=409, detail="Chưa có bảng giá đang áp dụng.")
    data = proposal["payload"]
    lifts = data.get("lifts") if isinstance(data, dict) else None
    if not isinstance(lifts, list) or not lifts:
        raise HTTPException(status_code=422, detail="Phương án cần ít nhất một thang.")
    items = query_many(
        db,
        query.SELECT_COMMERCIAL_PRICE_ITEMS_03,
        {"book": book["id"]},
    )
    item_by_id: dict[str, dict[str, Any]] = {str(item["id"]): item for item in items}
    quote_lines: list[dict[str, Any]] = []
    for lift in lifts:
        selected = lift.get("selectedPriceItemIds", [])
        if not isinstance(selected, list):
            raise HTTPException(status_code=422, detail="Dòng giá chọn không hợp lệ.")
        applicable = [
            item
            for item in items
            if (item["elevator_type"] is None or item["elevator_type"] == lift.get("elevatorType"))
            and (
                item["capacity_from_kg"] is None
                or lift.get("capacityKg", 0) >= item["capacity_from_kg"]
            )
            and (
                item["capacity_to_kg"] is None
                or lift.get("capacityKg", 0) <= item["capacity_to_kg"]
            )
        ]
        for item in applicable:
            if item["is_required"] and str(item["id"]) not in selected:
                raise HTTPException(
                    status_code=422,
                    detail=(
                        f"Cần chọn dòng giá bắt buộc {item['code']} cho thang {lift.get('code')}."
                    ),
                )
        for raw_item_id in selected:
            selected_item = item_by_id.get(str(raw_item_id))
            if selected_item is None:
                raise HTTPException(
                    status_code=422, detail="Dòng giá không thuộc bảng giá hiện hành."
                )
            if selected_item not in applicable:
                raise HTTPException(
                    status_code=422,
                    detail=f"Dòng giá {selected_item['code']} không áp dụng cho thang.",
                )
            stops = int(lift.get("stops", 0))
            base_stops = int(selected_item["base_stops"] or stops)
            stop_count = max(stops - base_stops, 0)
            amount = int(selected_item["unit_price"]) + stop_count * int(
                selected_item["stop_unit_price"]
            )
            quote_lines.append(
                {
                    "liftCode": lift["code"],
                    "liftName": lift["name"],
                    "itemId": str(selected_item["id"]),
                    "code": selected_item["code"],
                    "description": selected_item["label"],
                    "unit": selected_item["unit"],
                    "quantity": 1,
                    "unitPrice": amount,
                    "lineTotal": amount,
                }
            )
        if not selected:
            raise HTTPException(
                status_code=422, detail=f"Thang {lift.get('code')} chưa chọn hạng mục giá."
            )
    subtotal = sum(line["lineTotal"] for line in quote_lines)
    try:
        totals = calculate_quote_totals(
            subtotal, payload.discountAmount, int(book["vat_rate_basis_points"])
        )
    except ValueError as error:
        raise HTTPException(status_code=422, detail=str(error)) from None
    vat_amount = totals["vatAmount"]
    total = totals["totalAmount"]
    prior = query_one(
        db,
        query.SELECT_COMMERCIAL_QUOTATIONS_04,
        {"lead": proposal["lead_id"]},
    )
    if prior is None:
        raise HTTPException(status_code=500, detail="Không tạo được phiên bản báo giá.")
    row = query_one(
        db,
        query.INSERT_COMMERCIAL_QUOTATIONS_05,
        {
            "lead": proposal["lead_id"],
            "sale": principal.user_id,
            "proposal": proposal_id,
            "book": book["id"],
            "version": prior["version"],
            "lines": json.dumps(quote_lines, ensure_ascii=False),
            "subtotal": subtotal,
            "discount": payload.discountAmount,
            "reason": payload.discountReason,
            "vat_rate": book["vat_rate_basis_points"],
            "vat": vat_amount,
            "total": total,
            "valid": payload.validUntil,
        },
    )
    if row is None:
        raise HTTPException(status_code=500, detail="Không tạo được báo giá.")
    db.commit()
    return success_response(
        data={**row, "lineItems": quote_lines}, settings=request.app.state.settings
    )
