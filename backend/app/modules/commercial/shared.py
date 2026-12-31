"""Quy trình bảng giá, phương án, báo giá và hồ sơ thương mại."""

import json
from typing import Annotated, Any, Literal
from uuid import UUID

from fastapi import Depends, HTTPException
from sqlalchemy.orm import Session

from app.core.database import execute_query, get_db, query_many, query_one
from app.modules.commercial import shared_query as query
from app.modules.commercial.models import LiftInput
from app.utils.authorization import (
    AuthenticatedPrincipal,
    get_active_admin,
    get_active_media_user,
    get_active_sale,
)

DB = Annotated[Session, Depends(get_db)]
Admin = Annotated[AuthenticatedPrincipal, Depends(get_active_admin)]
Sale = Annotated[AuthenticatedPrincipal, Depends(get_active_sale)]
Principal = Annotated[AuthenticatedPrincipal, Depends(get_active_media_user)]


# Tính VAT đến đồng theo ROUND_HALF_UP và từ chối tổng tiền âm.
def calculate_quote_totals(
    subtotal: int, discount_amount: int, vat_rate_basis_points: int
) -> dict[str, int]:
    if subtotal < 0 or discount_amount < 0 or discount_amount > subtotal:
        raise ValueError("Chiết khấu cần nằm trong khoảng từ 0 đến tổng trước VAT.")
    if not 0 <= vat_rate_basis_points <= 10_000:
        raise ValueError("Thuế suất cần nằm trong khoảng từ 0 đến 10000 điểm cơ bản.")
    taxable = subtotal - discount_amount
    vat_amount = (taxable * vat_rate_basis_points + 5_000) // 10_000
    return {
        "subtotal": subtotal,
        "discountAmount": discount_amount,
        "taxableAmount": taxable,
        "vatAmount": vat_amount,
        "totalAmount": taxable + vat_amount,
    }


# Trả dòng giá và trạng thái phiên bản bảng giá.
def _price_book_detail(db: Session, price_book_id: UUID) -> dict[str, Any] | None:
    book = query_one(
        db,
        query.PRICE_BOOK_DETAIL_1,
        {"id": price_book_id},
    )
    if book is None:
        return None
    book["items"] = query_many(
        db,
        query.PRICE_BOOK_DETAIL_2,
        {"id": price_book_id},
    )
    return book


# Kiểm tra Sale hiện tại được giao Lead đang lập phương án hay không.
def _require_lead_owner(db: Session, lead_id: UUID, sale_id: UUID) -> dict[str, Any]:
    lead = query_one(
        db,
        query.REQUIRE_LEAD_OWNER_1,
        {"lead": lead_id, "sale": sale_id},
    )
    if lead is None:
        raise HTTPException(status_code=404, detail="Không tìm thấy Lead trong phạm vi Sale.")
    return lead


# Kiểm tra 5 kích thước bắt buộc của từng thang trước khi dựng bản vẽ sơ bộ.
def _missing_dimension_fields(lifts: list[LiftInput]) -> list[dict[str, Any]]:
    labels = (
        ("pitWidthMm", "Rộng PIT (mm)"),
        ("pitDepthMm", "Sâu PIT (mm)"),
        ("shaftWidthMm", "Rộng giếng thang (mm)"),
        ("shaftDepthMm", "Sâu giếng thang (mm)"),
        ("ohHeightMm", "Chiều cao OH (mm)"),
    )
    missing: list[dict[str, Any]] = []
    for lift in lifts:
        missing_keys: list[str] = []
        missing_labels: list[str] = []
        for field_name, field_label in labels:
            if getattr(lift, field_name) is None:
                missing_keys.append(field_name)
                missing_labels.append(field_label)
        if missing_keys:
            missing.append(
                {
                    "liftCode": lift.code,
                    "liftName": lift.name,
                    "missingFields": missing_keys,
                    "missingLabels": missing_labels,
                }
            )
    return missing


# Tính toán lại các trường kích thước còn thiếu từ payload JSON đã lưu.
def _missing_dimensions_from_payload(payload_data: Any) -> list[dict[str, Any]]:
    if not isinstance(payload_data, dict):
        return []
    raw_lifts = payload_data.get("lifts")
    if not isinstance(raw_lifts, list):
        return []
    labels = (
        ("pitWidthMm", "Rộng PIT (mm)"),
        ("pitDepthMm", "Sâu PIT (mm)"),
        ("shaftWidthMm", "Rộng giếng thang (mm)"),
        ("shaftDepthMm", "Sâu giếng thang (mm)"),
        ("ohHeightMm", "Chiều cao OH (mm)"),
    )
    missing: list[dict[str, Any]] = []
    for index, raw_lift in enumerate(raw_lifts):
        if not isinstance(raw_lift, dict):
            continue
        missing_keys: list[str] = []
        missing_labels: list[str] = []
        for field_name, field_label in labels:
            if raw_lift.get(field_name) is None:
                missing_keys.append(field_name)
                missing_labels.append(field_label)
        if missing_keys:
            missing.append(
                {
                    "liftCode": str(raw_lift.get("code") or f"TH-{index + 1}"),
                    "liftName": str(raw_lift.get("name") or f"Thang {index + 1}"),
                    "missingFields": missing_keys,
                    "missingLabels": missing_labels,
                }
            )
    return missing


# Tạo một bản chụp tài liệu bất biến và đưa yêu cầu vào hàng đợi render.
def _queue_document(
    db: Session,
    *,
    document_type: str,
    parent_type: str,
    parent_id: UUID,
    actor_id: UUID,
    snapshot: dict[str, Any],
) -> dict[str, Any]:
    profile = query_one(
        db,
        query.QUEUE_DOCUMENT_1,
        {},
    )
    if profile is not None:
        snapshot = {**profile, **snapshot}
    version = query_one(
        db,
        query.QUEUE_DOCUMENT_2,
        {"type": parent_type, "id": parent_id, "document_type": document_type},
    )
    if version is None:
        raise HTTPException(status_code=500, detail="Không tạo được phiên bản tài liệu.")
    row = query_one(
        db,
        query.QUEUE_DOCUMENT_3,
        {
            "document_type": document_type,
            "parent_type": parent_type,
            "parent_id": parent_id,
            "version": version["version"],
            "snapshot": json.dumps(snapshot, ensure_ascii=False, default=str),
            "actor": actor_id,
        },
    )
    if row is None:
        raise HTTPException(status_code=500, detail="Không tạo được yêu cầu sinh tài liệu.")
    return row


# Tạo dữ liệu đã duyệt cho mẫu báo giá và giữ nguyên giá trị lịch sử.
def _quotation_snapshot(db: Session, quotation_id: UUID) -> dict[str, Any]:
    row = query_one(
        db,
        query.QUOTATION_SNAPSHOT_1,
        {"id": quotation_id},
    )
    if row is None:
        raise HTTPException(status_code=404, detail="Không tìm thấy báo giá.")
    return {
        "documentNumber": f"BG-{str(row['id'])[:8].upper()}-V{row['version']}",
        "customerName": row["full_name"],
        "customerPhone": row["phone"],
        "customerAddress": row["address"],
        "lineItems": row["line_items"],
        "subtotal": row["subtotal"],
        "discountAmount": row["discount_amount"],
        "discountReason": row["discount_reason"],
        "vatRateBasisPoints": row["vat_rate_basis_points"],
        "vatAmount": row["vat_amount"],
        "totalAmount": row["total_amount"],
        "validUntil": row["valid_until"],
        "draftNotice": "DỰ THẢO — CHỜ KHÁCH HÀNG CUNG CẤP VÀ DUYỆT MẪU CHÍNH THỨC",
    }


# Tạo nháp đề nghị theo mốc và số còn thiếu sau khoản đã ghi nhận.
def ensure_payment_request(
    db: Session,
    contract_id: UUID,
    installment: Literal["DEPOSIT", "PRODUCTION", "DELIVERY", "HANDOVER"],
    *,
    site_id: UUID | None = None,
    actor_id: UUID | None = None,
) -> dict[str, Any] | None:
    contract = query_one(
        db,
        query.ENSURE_PAYMENT_REQUEST_1,
        {"id": contract_id},
    )
    if contract is None or contract["status"] != "SIGNED":
        return None
    existing = query_one(
        db,
        query.ENSURE_PAYMENT_REQUEST_2,
        {"contract": contract_id, "installment": installment},
    )
    if existing is not None:
        return existing
    total_amount = int(contract["total_amount"]) if contract["total_amount"] is not None else None
    targets = {"DEPOSIT": 0, "PRODUCTION": 40, "DELIVERY": 90, "HANDOVER": 100}
    target_percent = targets[installment]
    if installment == "DEPOSIT":
        cumulative_due = min(30_000_000, total_amount) if total_amount is not None else 30_000_000
        if cumulative_due <= 0:
            return None
        receipt_installments = ["DEPOSIT"]
    elif total_amount is None:
        return None
    else:
        cumulative_due = (total_amount * target_percent + 99) // 100
        receipt_installments = ["DEPOSIT", "PRODUCTION", "DELIVERY", "HANDOVER"]
    confirmed = query_one(
        db,
        query.ENSURE_PAYMENT_REQUEST_3,
        {"contract": contract_id, "installments": receipt_installments},
    )
    pending = query_one(
        db,
        query.ENSURE_PAYMENT_REQUEST_4,
        {"contract": contract_id, "installments": receipt_installments},
    )
    already_requested = query_one(
        db,
        query.ENSURE_PAYMENT_REQUEST_5,
        {
            "contract": contract_id,
            "target_percent": target_percent,
            "only_installment": installment == "DEPOSIT",
            "installment": installment,
        },
    )
    covered = max(
        int(confirmed["amount"] if confirmed else 0) + int(pending["amount"] if pending else 0),
        int(already_requested["amount"] if already_requested else 0),
    )
    amount = max(cumulative_due - covered, 0)
    if amount == 0:
        return None
    sequence = query_one(
        db,
        query.ENSURE_PAYMENT_REQUEST_6,
        {"contract": contract_id, "installment": installment},
    )
    if sequence is None:
        raise HTTPException(status_code=500, detail="Không tạo được số thứ tự đề nghị.")
    row = query_one(
        db,
        query.ENSURE_PAYMENT_REQUEST_7,
        {
            "contract": contract_id,
            "site": site_id,
            "installment": installment,
            "percent": target_percent,
            "due": cumulative_due,
            "amount": amount,
            "sequence": sequence["next_sequence"],
            "actor": actor_id or contract["sale_id"],
        },
    )
    if row is None:
        raise HTTPException(status_code=500, detail="Không tạo được đề nghị thanh toán.")
    document = _queue_document(
        db,
        document_type="PAYMENT_REQUEST",
        parent_type="PAYMENT_REQUEST",
        parent_id=row["id"],
        actor_id=actor_id or contract["sale_id"],
        snapshot={
            "documentNumber": f"DNTT-{str(row['id'])[:8].upper()}",
            "contractNumber": f"HD-{str(contract_id)[:8].upper()}",
            "customerName": contract["customer_name"],
            "customerAddress": contract["customer_address"],
            "serviceName": contract["service_name"],
            "installment": installment,
            "targetPercent": target_percent,
            "cumulativeDue": cumulative_due,
            "amount": amount,
            "totalAmount": total_amount,
            "draftNotice": "DỰ THẢO — CHỜ KẾ TOÁN KIỂM TRA",
        },
    )
    return {**row, "document": document}


# Đưa đề nghị vào trạng thái đã phát hành sau khi Kế toán kiểm tra.
def issue_payment_request(db: Session, payment_request_id: UUID, actor_id: UUID) -> dict[str, Any]:
    row = query_one(
        db,
        query.ISSUE_PAYMENT_REQUEST_1,
        {"id": payment_request_id, "actor": actor_id},
    )
    if row is None:
        raise HTTPException(
            status_code=409, detail="Đề nghị thanh toán không còn ở trạng thái nháp."
        )
    request = query_one(
        db,
        query.ISSUE_PAYMENT_REQUEST_2,
        {"contract": row["contractId"]},
    )
    _queue_document(
        db,
        document_type="PAYMENT_REQUEST",
        parent_type="PAYMENT_REQUEST",
        parent_id=payment_request_id,
        actor_id=actor_id,
        snapshot={
            "documentNumber": f"DNTT-{str(payment_request_id)[:8].upper()}-PH",
            "contractNumber": f"HD-{str(row['contractId'])[:8].upper()}",
            "customerName": request["customer_name"] if request else "",
            "customerAddress": request["customer_address"] if request else "",
            "serviceName": request["service_name"] if request else "",
            "installment": row["installment"],
            "amount": row["amount"],
            "draftNotice": "ĐỀ NGHỊ THANH TOÁN",
        },
    )
    return row


# Tạo một phiếu xác nhận duy nhất sau khi Kế toán đối soát khoản thực nhận.
def create_payment_receipt_document(
    db: Session, receipt_id: UUID, actor_id: UUID
) -> dict[str, Any]:
    receipt = query_one(
        db,
        query.CREATE_PAYMENT_RECEIPT_DOCUMENT_1,
        {"id": receipt_id},
    )
    if receipt is None:
        raise HTTPException(status_code=409, detail="Khoản thu chưa được Kế toán xác nhận.")
    existing = query_one(
        db,
        query.CREATE_PAYMENT_RECEIPT_DOCUMENT_2,
        {"id": receipt_id},
    )
    if existing is not None:
        return existing
    document = _queue_document(
        db,
        document_type="PAYMENT_RECEIPT",
        parent_type="PAYMENT_RECEIPT",
        parent_id=receipt_id,
        actor_id=actor_id,
        snapshot={
            "documentNumber": f"XNTT-{str(receipt_id)[:8].upper()}",
            "contractNumber": f"HD-{str(receipt['contract_id'])[:8].upper()}",
            "customerName": receipt["customer_name"],
            "customerAddress": receipt["customer_address"],
            "serviceName": receipt["service_name"],
            "installment": receipt["installment"],
            "amount": receipt["amount"],
            "paymentReference": receipt["payment_reference"],
            "receivedAt": receipt["received_at"],
            "confirmedAt": receipt["confirmed_at"],
            "draftNotice": "PHIẾU XÁC NHẬN KHOẢN TIỀN ĐÃ ĐỐI SOÁT",
        },
    )
    execute_query(
        db,
        query.CREATE_PAYMENT_RECEIPT_DOCUMENT_3,
        {"document": document["id"], "receipt": receipt_id},
    )
    return document


# Đóng các đề nghị đã gửi khi Kế toán đối soát đủ ngưỡng lũy kế.
def settle_payment_requests(db: Session, contract_id: UUID) -> None:
    execute_query(
        db,
        query.SETTLE_PAYMENT_REQUESTS_1,
        {"contract": contract_id},
    )


# Kiểm tra người dùng có quyền xem các đợt thu của hợp đồng hay không.
def _require_contract_finance_access(
    db: Session, principal: AuthenticatedPrincipal, contract_id: UUID
) -> dict[str, Any]:
    row = query_one(
        db,
        query.REQUIRE_CONTRACT_FINANCE_ACCESS_1,
        {"id": contract_id},
    )
    if row is None:
        raise HTTPException(status_code=404, detail="Không tìm thấy hợp đồng.")
    can_read = principal.role == "ADMIN" and principal.admin_scope == "GLOBAL"
    can_read = can_read or (principal.role == "SALE" and row["sale_id"] == principal.user_id)
    can_read = (
        can_read
        or query_one(
            db,
            query.REQUIRE_CONTRACT_FINANCE_ACCESS_2,
            {"user": principal.user_id},
        )
        is not None
    )
    if not can_read:
        raise HTTPException(status_code=403, detail="Không có quyền xem hồ sơ thanh toán.")
    return row
