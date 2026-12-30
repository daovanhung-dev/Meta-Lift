"""Quy trình bảng giá, phương án, báo giá và hồ sơ thương mại."""

import json
from datetime import UTC, date, datetime, timedelta
from decimal import Decimal
from pathlib import Path
from typing import Annotated, Any, Literal
from uuid import UUID

from fastapi import APIRouter, Depends, HTTPException, Request
from fastapi.responses import FileResponse
from pydantic import BaseModel, ConfigDict, Field, model_validator
from sqlalchemy.orm import Session

from app.core.config import Settings
from app.core.database import execute_query, get_db, query_many, query_one
from app.core.responses import ApiResponse, success_response
from app.core.security.authorization import (
    AuthenticatedPrincipal,
    get_active_admin,
    get_active_media_user,
    get_active_sale,
)

router = APIRouter(tags=["commercial"])
DB = Annotated[Session, Depends(get_db)]
Admin = Annotated[AuthenticatedPrincipal, Depends(get_active_admin)]
Sale = Annotated[AuthenticatedPrincipal, Depends(get_active_sale)]
Principal = Annotated[AuthenticatedPrincipal, Depends(get_active_media_user)]


# Nhận một dòng giá có quy tắc áp dụng theo loại, tải trọng và điểm dừng.
class PriceItemInput(BaseModel):
    model_config = ConfigDict(extra="forbid", str_strip_whitespace=True)

    code: str = Field(min_length=1, max_length=64)
    label: str = Field(min_length=1, max_length=255)
    unit: str = Field(default="bộ", min_length=1, max_length=32)
    unitPrice: int = Field(ge=0, le=10_000_000_000)
    elevatorType: Literal["GLASS", "MASONRY"] | None = None
    capacityFromKg: int | None = Field(default=None, ge=1, le=100_000)
    capacityToKg: int | None = Field(default=None, ge=1, le=100_000)
    baseStops: int | None = Field(default=None, ge=1, le=100)
    stopUnitPrice: int = Field(default=0, ge=0, le=10_000_000_000)
    required: bool = False

    # Từ chối khoảng tải trọng có điểm bắt đầu lớn hơn điểm kết thúc.
    @model_validator(mode="after")
    def validate_capacity_range(self) -> "PriceItemInput":
        if (
            self.capacityFromKg is not None
            and self.capacityToKg is not None
            and self.capacityToKg < self.capacityFromKg
        ):
            raise ValueError("capacityToKg không thể nhỏ hơn capacityFromKg.")
        return self


# Nhận cấu hình bảng giá và các dòng giá sẽ được áp dụng cùng phiên bản.
class PriceBookInput(BaseModel):
    model_config = ConfigDict(extra="forbid", str_strip_whitespace=True)

    name: str = Field(min_length=1, max_length=160)
    vatRateBasisPoints: int = Field(ge=0, le=10_000)
    validFrom: date
    validUntil: date | None = None
    items: list[PriceItemInput] = Field(min_length=1, max_length=500)

    # Từ chối bảng giá có mã trùng hoặc khoảng hiệu lực sai.
    @model_validator(mode="after")
    def validate_items(self) -> "PriceBookInput":
        codes = [item.code.casefold() for item in self.items]
        if len(codes) != len(set(codes)):
            raise ValueError("Mã dòng giá không được trùng trong cùng bảng giá.")
        if self.validUntil is not None and self.validUntil < self.validFrom:
            raise ValueError("validUntil không thể trước validFrom.")
        return self


# Nhận cấu hình từng thang và số đo dự kiến cho phương án sơ bộ.
class LiftInput(BaseModel):
    model_config = ConfigDict(extra="forbid", str_strip_whitespace=True)

    code: str = Field(min_length=1, max_length=48)
    name: str = Field(min_length=1, max_length=160)
    elevatorType: Literal["GLASS", "MASONRY"]
    capacityKg: int = Field(gt=0, le=100_000)
    speedMetersPerSecond: Decimal = Field(gt=0, le=20)
    floorCount: int = Field(ge=1, le=100)
    stops: int = Field(ge=1, le=100)
    pitWidthMm: int | None = Field(default=None, gt=0, le=100_000)
    pitDepthMm: int | None = Field(default=None, gt=0, le=100_000)
    shaftWidthMm: int | None = Field(default=None, gt=0, le=100_000)
    shaftDepthMm: int | None = Field(default=None, gt=0, le=100_000)
    ohHeightMm: int | None = Field(default=None, gt=0, le=100_000)
    floorHeightsMm: list[int] = Field(default_factory=list, max_length=100)
    selectedPriceItemIds: list[UUID] = Field(default_factory=list, max_length=100)
    cabinFinish: str | None = Field(default=None, max_length=255)
    doorFinish: str | None = Field(default=None, max_length=255)

    # Yêu cầu số lượng chiều cao tầng khớp với tầng đã khai báo.
    @model_validator(mode="after")
    def validate_floor_heights(self) -> "LiftInput":
        if self.floorHeightsMm and len(self.floorHeightsMm) != self.floorCount:
            raise ValueError("Số chiều cao tầng phải bằng floorCount.")
        if any(height <= 0 or height > 100_000 for height in self.floorHeightsMm):
            raise ValueError("Mỗi chiều cao tầng phải nằm trong khoảng 1 đến 100000 mm.")
        if len(self.selectedPriceItemIds) != len(set(self.selectedPriceItemIds)):
            raise ValueError("selectedPriceItemIds không được trùng.")
        return self


# Nhận nhiều thang trong một phương án thương mại.
class ProposalInput(BaseModel):
    model_config = ConfigDict(extra="forbid", str_strip_whitespace=True)

    siteAddress: str = Field(min_length=1, max_length=4000)
    houseType: Literal["NEW", "RENOVATION"]
    lifts: list[LiftInput] = Field(min_length=1, max_length=20)

    # Từ chối mã thang trùng trong cùng một phương án.
    @model_validator(mode="after")
    def validate_lift_codes(self) -> "ProposalInput":
        codes = [lift.code.casefold() for lift in self.lifts]
        if len(codes) != len(set(codes)):
            raise ValueError("Mã thang không được trùng trong cùng phương án.")
        return self


# Nhận chiết khấu, lý do và ngày hết hạn báo giá.
class QuotationInput(BaseModel):
    model_config = ConfigDict(extra="forbid", str_strip_whitespace=True)

    discountAmount: int = Field(default=0, ge=0, le=10_000_000_000)
    discountReason: str | None = Field(default=None, max_length=1000)
    validUntil: date

    # Yêu cầu lý do khi Sale xin chiết khấu.
    @model_validator(mode="after")
    def validate_discount_reason(self) -> "QuotationInput":
        if self.discountAmount > 0 and not (self.discountReason or "").strip():
            raise ValueError("Chiết khấu cần có lý do.")
        return self


# Nhận quyết định duyệt hoặc lý do cần chỉnh báo giá.
class QuotationDecision(BaseModel):
    model_config = ConfigDict(extra="forbid", str_strip_whitespace=True)

    decision: Literal["APPROVE", "REQUEST_CHANGES", "REJECT"]
    reason: str | None = Field(default=None, max_length=2000)

    # Bắt buộc lý do cho yêu cầu sửa hoặc từ chối báo giá.
    @model_validator(mode="after")
    def validate_reason(self) -> "QuotationDecision":
        if self.decision != "APPROVE" and not (self.reason or "").strip():
            raise ValueError("Yêu cầu sửa hoặc từ chối cần có lý do.")
        return self


# Nhận thông tin Sale đã chia sẻ tài liệu và bằng chứng gửi khách.
class DocumentDeliveryInput(BaseModel):
    model_config = ConfigDict(extra="forbid", str_strip_whitespace=True)

    channel: Literal["IN_PERSON", "ZALO", "EMAIL", "OTHER"]
    deliveredAt: datetime
    externalReference: str | None = Field(default=None, max_length=1000)
    evidenceRefs: list[str] = Field(default_factory=list, max_length=12)

    # Yêu cầu thời điểm có múi giờ và ít nhất một căn cứ gửi hồ sơ.
    @model_validator(mode="after")
    def validate_delivery(self) -> "DocumentDeliveryInput":
        if self.deliveredAt.tzinfo is None or self.deliveredAt.utcoffset() is None:
            raise ValueError("deliveredAt cần có múi giờ.")
        tolerance = timedelta(seconds=Settings.constants.client_clock_skew_tolerance_seconds)
        if self.deliveredAt > datetime.now(UTC) + tolerance:
            raise ValueError("deliveredAt không được nằm trong tương lai.")
        if not (self.externalReference or "").strip() and not self.evidenceRefs:
            raise ValueError("Cần mã tham chiếu hoặc bằng chứng đã gửi.")
        if any(not ref.strip() for ref in self.evidenceRefs):
            raise ValueError("Tham chiếu bằng chứng không được rỗng.")
        return self


# Nhận thông tin pháp nhân và tài khoản nhận tiền do Admin cấu hình.
class CommercialProfileInput(BaseModel):
    model_config = ConfigDict(extra="forbid", str_strip_whitespace=True)

    companyName: str = Field(min_length=1, max_length=255)
    companyAddress: str = Field(min_length=1, max_length=4000)
    taxCode: str = Field(default="", max_length=32)
    representative: str = Field(default="", max_length=255)
    bankName: str = Field(default="", max_length=255)
    bankAccountName: str = Field(default="", max_length=255)
    bankAccountNumber: str = Field(default="", max_length=64)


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
        """SELECT id,name,version,vat_rate_basis_points AS "vatRateBasisPoints",
                  valid_from AS "validFrom",valid_until AS "validUntil",status,
                  created_at AS "createdAt",approved_by AS "approvedBy"
           FROM metalift.commercial_price_books WHERE id=:id""",
        {"id": price_book_id},
    )
    if book is None:
        return None
    book["items"] = query_many(
        db,
        """SELECT id,code,label,unit,unit_price AS "unitPrice",
                  elevator_type AS "elevatorType",capacity_from_kg AS "capacityFromKg",
                  capacity_to_kg AS "capacityToKg",base_stops AS "baseStops",
                  stop_unit_price AS "stopUnitPrice",is_required AS required
           FROM metalift.commercial_price_items WHERE price_book_id=:id
           ORDER BY sort_order,code""",
        {"id": price_book_id},
    )
    return book


# Tạo phiên bản bảng giá nháp cùng các dòng giá.
@router.post("/admin/price-books", response_model=ApiResponse, status_code=201)
def create_price_book(payload: PriceBookInput, principal: Admin, db: DB) -> ApiResponse:
    if principal.admin_scope != "GLOBAL":
        raise HTTPException(
            status_code=403, detail="Chỉ Admin toàn hệ thống được quản lý bảng giá."
        )
    execute_query(
        db,
        "SELECT pg_advisory_xact_lock(hashtext('commercial_price_book:' || CAST(:name AS text)))",
        {"name": payload.name},
    )
    row = query_one(
        db,
        """SELECT COALESCE(max(version),0)+1 AS version
           FROM metalift.commercial_price_books WHERE name=:name""",
        {"name": payload.name},
    )
    if row is None:
        raise HTTPException(status_code=500, detail="Không tạo được phiên bản bảng giá.")
    book = query_one(
        db,
        """INSERT INTO metalift.commercial_price_books
           (name,version,vat_rate_basis_points,valid_from,valid_until,created_by)
           VALUES (:name,:version,:vat,:start,:end,:actor)
           RETURNING id""",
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
            """INSERT INTO metalift.commercial_price_items
               (price_book_id,code,label,unit,unit_price,elevator_type,
                capacity_from_kg,capacity_to_kg,base_stops,stop_unit_price,is_required,sort_order)
               VALUES (:book,:code,:label,:unit,:price,:type,:cap_from,:cap_to,
                       :stops,:stop_price,:required,:sort)""",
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


# Liệt kê bảng giá có phiên bản mới nhất trước.
@router.get("/admin/price-books", response_model=ApiResponse)
def list_price_books(principal: Admin, db: DB) -> ApiResponse:
    if principal.admin_scope != "GLOBAL":
        raise HTTPException(status_code=403, detail="Chỉ Admin toàn hệ thống được xem bảng giá.")
    rows = query_many(
        db,
        """SELECT id,name,version,vat_rate_basis_points AS "vatRateBasisPoints",
                  valid_from AS "validFrom",valid_until AS "validUntil",status,
                  created_at AS "createdAt"
           FROM metalift.commercial_price_books ORDER BY created_at DESC,id DESC""",
        {},
    )
    return success_response(data=rows)


# Sale chỉ đọc bảng giá đang hiệu lực để lập phương án thương mại.
@router.get("/sale/price-books/active", response_model=ApiResponse)
def get_active_price_book(principal: Sale, db: DB) -> ApiResponse:
    book = query_one(
        db,
        """SELECT id FROM metalift.commercial_price_books
           WHERE status='ACTIVE' AND valid_from<=:today
             AND (valid_until IS NULL OR valid_until>=:today)
           ORDER BY version DESC LIMIT 1""",
        {"today": datetime.now(UTC).date()},
    )
    if book is None:
        return success_response(data=None)
    return success_response(data=_price_book_detail(db, book["id"]))


# Admin đọc hồ sơ công ty được đưa vào bản chụp tài liệu mới.
@router.get("/admin/commercial-profile", response_model=ApiResponse)
def get_commercial_profile(principal: Admin, db: DB) -> ApiResponse:
    if principal.admin_scope != "GLOBAL":
        raise HTTPException(
            status_code=403, detail="Chỉ Admin toàn hệ thống được xem hồ sơ công ty."
        )
    row = query_one(
        db,
        """SELECT company_name AS "companyName",company_address AS "companyAddress",
                  tax_code AS "taxCode",representative,bank_name AS "bankName",
                  bank_account_name AS "bankAccountName",
                  bank_account_number AS "bankAccountNumber",updated_at AS "updatedAt"
           FROM metalift.commercial_profiles WHERE id=1""",
        {},
    )
    return success_response(data=row or {})


# Admin cập nhật thông tin doanh nghiệp cho các tài liệu mới.
@router.put("/admin/commercial-profile", response_model=ApiResponse)
def update_commercial_profile(
    payload: CommercialProfileInput, principal: Admin, db: DB, request: Request
) -> ApiResponse:
    if principal.admin_scope != "GLOBAL":
        raise HTTPException(
            status_code=403, detail="Chỉ Admin toàn hệ thống được cập nhật hồ sơ công ty."
        )
    row = query_one(
        db,
        """INSERT INTO metalift.commercial_profiles
           (id,company_name,company_address,tax_code,representative,bank_name,
            bank_account_name,bank_account_number,updated_by,updated_at)
           VALUES (1,:name,:address,:tax,:representative,:bank,:account_name,:account,:actor,
                   clock_timestamp())
           ON CONFLICT (id) DO UPDATE SET company_name=EXCLUDED.company_name,
             company_address=EXCLUDED.company_address,tax_code=EXCLUDED.tax_code,
             representative=EXCLUDED.representative,bank_name=EXCLUDED.bank_name,
             bank_account_name=EXCLUDED.bank_account_name,
             bank_account_number=EXCLUDED.bank_account_number,updated_by=EXCLUDED.updated_by,
             updated_at=clock_timestamp()
           RETURNING company_name AS "companyName",company_address AS "companyAddress",
             tax_code AS "taxCode",representative,bank_name AS "bankName",
             bank_account_name AS "bankAccountName",bank_account_number AS "bankAccountNumber",
             updated_at AS "updatedAt" """,
        {
            "name": payload.companyName,
            "address": payload.companyAddress,
            "tax": payload.taxCode,
            "representative": payload.representative,
            "bank": payload.bankName,
            "account_name": payload.bankAccountName,
            "account": payload.bankAccountNumber,
            "actor": principal.user_id,
        },
    )
    db.commit()
    return success_response(data=row, settings=request.app.state.settings)


# Đọc đầy đủ một phiên bản bảng giá.
@router.get("/admin/price-books/{price_book_id}", response_model=ApiResponse)
def get_price_book(price_book_id: UUID, principal: Admin, db: DB) -> ApiResponse:
    if principal.admin_scope != "GLOBAL":
        raise HTTPException(status_code=403, detail="Chỉ Admin toàn hệ thống được xem bảng giá.")
    detail = _price_book_detail(db, price_book_id)
    if detail is None:
        raise HTTPException(status_code=404, detail="Không tìm thấy bảng giá.")
    return success_response(data=detail)


# Kích hoạt bảng giá và ngừng áp dụng bảng giá hiện hành trong một transaction.
@router.post("/admin/price-books/{price_book_id}/publish", response_model=ApiResponse)
def publish_price_book(price_book_id: UUID, principal: Admin, db: DB) -> ApiResponse:
    if principal.admin_scope != "GLOBAL":
        raise HTTPException(
            status_code=403, detail="Chỉ Admin toàn hệ thống được kích hoạt bảng giá."
        )
    row = query_one(
        db,
        """SELECT id,valid_from,valid_until,status FROM metalift.commercial_price_books
           WHERE id=:id FOR UPDATE""",
        {"id": price_book_id},
    )
    if row is None:
        raise HTTPException(status_code=404, detail="Không tìm thấy bảng giá.")
    today = datetime.now(UTC).date()
    if row["valid_from"] > today or (row["valid_until"] is not None and row["valid_until"] < today):
        raise HTTPException(status_code=409, detail="Bảng giá chưa hoặc đã hết thời hạn áp dụng.")
    if not query_one(
        db,
        "SELECT id FROM metalift.commercial_price_items WHERE price_book_id=:id LIMIT 1",
        {"id": price_book_id},
    ):
        raise HTTPException(status_code=409, detail="Bảng giá chưa có dòng giá.")
    execute_query(
        db,
        """UPDATE metalift.commercial_price_books SET status='INACTIVE',updated_at=clock_timestamp()
           WHERE status='ACTIVE' AND id<>:id""",
        {"id": price_book_id},
    )
    updated = query_one(
        db,
        """UPDATE metalift.commercial_price_books
           SET status='ACTIVE',approved_by=:actor,updated_at=clock_timestamp()
           WHERE id=:id RETURNING id""",
        {"id": price_book_id, "actor": principal.user_id},
    )
    if updated is None:
        raise HTTPException(status_code=500, detail="Không kích hoạt được bảng giá.")
    db.commit()
    return success_response(data=_price_book_detail(db, updated["id"]))


# Kiểm tra Sale hiện tại được giao Lead đang lập phương án hay không.
def _require_lead_owner(db: Session, lead_id: UUID, sale_id: UUID) -> dict[str, Any]:
    lead = query_one(
        db,
        """SELECT id,full_name AS "fullName",phone,address,age
           FROM metalift.leads WHERE id=:lead AND sale_id=:sale""",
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


# Tạo phương án thang máy có nhiều cấu hình độc lập cho một Lead.
@router.post("/sale/leads/{lead_id}/proposals", response_model=ApiResponse, status_code=201)
def create_proposal(lead_id: UUID, payload: ProposalInput, principal: Sale, db: DB) -> ApiResponse:
    lead = _require_lead_owner(db, lead_id, principal.user_id)
    missing_dimensions = _missing_dimension_fields(payload.lifts)
    version = query_one(
        db,
        """SELECT COALESCE(max(version),0)+1 AS version
           FROM metalift.lift_proposals WHERE lead_id=:lead""",
        {"lead": lead_id},
    )
    if version is None:
        raise HTTPException(status_code=500, detail="Không tạo được phiên bản phương án.")
    proposal = query_one(
        db,
        """INSERT INTO metalift.lift_proposals(lead_id,sale_id,version,payload)
           VALUES (:lead,:sale,:version,CAST(:payload AS jsonb))
           RETURNING id,version,status,created_at AS "createdAt" """,
        {
            "lead": lead_id,
            "sale": principal.user_id,
            "version": version["version"],
            "payload": payload.model_dump_json(),
        },
    )
    if proposal is None:
        raise HTTPException(status_code=500, detail="Không tạo được phương án.")
    drawing = None
    if not missing_dimensions:
        drawing = _queue_document(
            db,
            document_type="DRAWING",
            parent_type="PROPOSAL",
            parent_id=proposal["id"],
            actor_id=principal.user_id,
            snapshot={
                "documentNumber": f"PA-{str(proposal['id'])[:8].upper()}-V{proposal['version']}",
                "customerName": lead["fullName"],
                "customerPhone": lead["phone"],
                "customerAddress": lead["address"],
                "siteAddress": payload.siteAddress,
                "houseType": payload.houseType,
                "lifts": [lift.model_dump(mode="json") for lift in payload.lifts],
                "draftNotice": "BẢN VẼ SƠ BỘ — KHÔNG DÙNG ĐỂ THI CÔNG",
            },
        )
    db.commit()
    notice = (
        "Đã lưu nháp phương án; cần bổ sung đủ kích thước PIT, giếng thang và OH để dựng bản vẽ."
        if missing_dimensions
        else "Đã lưu phương án và xếp hàng dựng bản vẽ sơ bộ."
    )
    return success_response(
        message=notice,
        data={
            **proposal,
            "customer": lead,
            "proposal": payload.model_dump(),
            "drawing": drawing,
            "isDraftOnly": bool(missing_dimensions),
            "missingDimensions": missing_dimensions,
        },
    )


# Cập nhật phương án nháp để bổ sung kích thước còn thiếu và dựng bản vẽ sơ bộ.
@router.put("/sale/proposals/{proposal_id}", response_model=ApiResponse)
def update_proposal(
    proposal_id: UUID,
    payload: ProposalInput,
    principal: Sale,
    db: DB,
) -> ApiResponse:
    proposal = query_one(
        db,
        """SELECT p.id, p.lead_id AS "leadId", p.version, p.status
           FROM metalift.lift_proposals p
           WHERE p.id=:id AND p.sale_id=:sale FOR UPDATE""",
        {"id": proposal_id, "sale": principal.user_id},
    )
    if proposal is None:
        raise HTTPException(status_code=404, detail="Không tìm thấy phương án.")
    locked_quote = query_one(
        db,
        """SELECT id FROM metalift.commercial_quotations
           WHERE proposal_id=:id AND status IN ('PENDING_APPROVAL','APPROVED','SENT','ACCEPTED')
           LIMIT 1""",
        {"id": proposal_id},
    )
    if locked_quote is not None:
        raise HTTPException(
            status_code=409,
            detail="Phương án đã gắn báo giá trình duyệt hoặc đã duyệt, không thể sửa.",
        )
    lead = _require_lead_owner(db, UUID(str(proposal["leadId"])), principal.user_id)
    missing_dimensions = _missing_dimension_fields(payload.lifts)
    updated = query_one(
        db,
        """UPDATE metalift.lift_proposals
           SET payload=CAST(:payload AS jsonb), updated_at=clock_timestamp()
           WHERE id=:id
           RETURNING id,version,status,created_at AS "createdAt",updated_at AS "updatedAt" """,
        {"id": proposal_id, "payload": payload.model_dump_json()},
    )
    if updated is None:
        raise HTTPException(status_code=500, detail="Không cập nhật được phương án.")
    drawing = None
    if not missing_dimensions:
        drawing = _queue_document(
            db,
            document_type="DRAWING",
            parent_type="PROPOSAL",
            parent_id=proposal_id,
            actor_id=principal.user_id,
            snapshot={
                "documentNumber": f"PA-{str(proposal_id)[:8].upper()}-V{updated['version']}",
                "customerName": lead["fullName"],
                "customerPhone": lead["phone"],
                "customerAddress": lead["address"],
                "siteAddress": payload.siteAddress,
                "houseType": payload.houseType,
                "lifts": [lift.model_dump(mode="json") for lift in payload.lifts],
                "draftNotice": "BẢN VẼ SƠ BỘ — KHÔNG DÙNG ĐỂ THI CÔNG",
            },
        )
    db.commit()
    notice = (
        "Đã cập nhật nháp phương án; vẫn còn thiếu kích thước để dựng bản vẽ."
        if missing_dimensions
        else "Đã bổ sung đủ kích thước và xếp hàng dựng bản vẽ sơ bộ."
    )
    return success_response(
        message=notice,
        data={
            **updated,
            "customer": lead,
            "proposal": payload.model_dump(),
            "drawing": drawing,
            "isDraftOnly": bool(missing_dimensions),
            "missingDimensions": missing_dimensions,
        },
    )


# Liệt kê phương án và trạng thái bản vẽ sơ bộ trong phạm vi Sale hiện tại.
@router.get("/sale/proposals", response_model=ApiResponse)
def list_proposals(principal: Sale, db: DB) -> ApiResponse:
    rows = query_many(
        db,
        """SELECT p.id,p.lead_id AS "leadId",l.full_name AS "customerName",
                  p.version,p.status,p.payload,p.created_at AS "createdAt",
                  drawing.id AS "drawingId",drawing.status AS "drawingStatus",
                  drawing.error_code AS "drawingErrorCode"
           FROM metalift.lift_proposals p
           JOIN metalift.leads l ON l.id=p.lead_id
           LEFT JOIN LATERAL (
               SELECT d.id,d.status,d.error_code
               FROM metalift.commercial_documents d
               WHERE d.parent_type='PROPOSAL' AND d.parent_id=p.id
                 AND d.document_type='DRAWING'
               ORDER BY d.version DESC LIMIT 1
           ) drawing ON TRUE
           WHERE p.sale_id=:sale
           ORDER BY p.created_at DESC,p.id DESC""",
        {"sale": principal.user_id},
    )
    enriched = []
    for row in rows:
        missing = _missing_dimensions_from_payload(row.get("payload"))
        enriched.append(
            {
                **row,
                "isDraftOnly": bool(missing),
                "missingDimensions": missing,
            }
        )
    return success_response(data=enriched)


# Xem phương án cùng các báo giá liên quan.
@router.get("/sale/proposals/{proposal_id}", response_model=ApiResponse)
def get_proposal(proposal_id: UUID, principal: Sale, db: DB) -> ApiResponse:
    row = query_one(
        db,
        """SELECT id,lead_id AS "leadId",sale_id AS "saleId",version,status,payload,
                  created_at AS "createdAt",updated_at AS "updatedAt"
           FROM metalift.lift_proposals WHERE id=:id AND sale_id=:sale""",
        {"id": proposal_id, "sale": principal.user_id},
    )
    if row is None:
        raise HTTPException(status_code=404, detail="Không tìm thấy phương án.")
    quotes = query_many(
        db,
        """SELECT id,version,status,subtotal,discount_amount AS "discountAmount",
                  vat_amount AS "vatAmount",total_amount AS "totalAmount",
                  valid_until AS "validUntil",created_at AS "createdAt"
           FROM metalift.commercial_quotations WHERE proposal_id=:id ORDER BY version DESC""",
        {"id": proposal_id},
    )
    return success_response(data={"proposal": row, "quotations": quotes})


# Liệt kê các phiên bản bản vẽ của phương án.
@router.get("/sale/proposals/{proposal_id}/drawings", response_model=ApiResponse)
def list_proposal_drawings(proposal_id: UUID, principal: Sale, db: DB) -> ApiResponse:
    proposal = query_one(
        db,
        "SELECT id FROM metalift.lift_proposals WHERE id=:id AND sale_id=:sale",
        {"id": proposal_id, "sale": principal.user_id},
    )
    if proposal is None:
        raise HTTPException(status_code=404, detail="Không tìm thấy phương án.")
    rows = query_many(
        db,
        """SELECT id,version,status,error_code AS "errorCode",
                  created_at AS "createdAt",completed_at AS "completedAt"
           FROM metalift.commercial_documents
           WHERE parent_type='PROPOSAL' AND parent_id=:id AND document_type='DRAWING'
           ORDER BY version DESC""",
        {"id": proposal_id},
    )
    return success_response(data=rows)


# Tạo báo giá từ phiên bản bảng giá đang hiệu lực và đóng băng các giá trị.
@router.post(
    "/sale/proposals/{proposal_id}/quotations", response_model=ApiResponse, status_code=201
)
def create_quotation(
    proposal_id: UUID,
    payload: QuotationInput,
    principal: Sale,
    db: DB,
    request: Request,
) -> ApiResponse:
    proposal = query_one(
        db,
        """SELECT id,lead_id,sale_id,version,payload FROM metalift.lift_proposals
           WHERE id=:id AND sale_id=:sale FOR UPDATE""",
        {"id": proposal_id, "sale": principal.user_id},
    )
    if proposal is None:
        raise HTTPException(status_code=404, detail="Không tìm thấy phương án.")
    if payload.validUntil < datetime.now(UTC).date():
        raise HTTPException(status_code=422, detail="Ngày hết hạn báo giá đã qua.")
    book = query_one(
        db,
        """SELECT id,vat_rate_basis_points FROM metalift.commercial_price_books
           WHERE status='ACTIVE' AND valid_from<=:today
             AND (valid_until IS NULL OR valid_until>=:today)
           ORDER BY version DESC LIMIT 1 FOR SHARE""",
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
        """SELECT id,code,label,unit,unit_price,elevator_type,capacity_from_kg,
                  capacity_to_kg,base_stops,stop_unit_price,is_required
           FROM metalift.commercial_price_items WHERE price_book_id=:book""",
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
        """SELECT COALESCE(max(version),0)+1 AS version
           FROM metalift.commercial_quotations WHERE lead_id=:lead""",
        {"lead": proposal["lead_id"]},
    )
    if prior is None:
        raise HTTPException(status_code=500, detail="Không tạo được phiên bản báo giá.")
    row = query_one(
        db,
        """INSERT INTO metalift.commercial_quotations
           (lead_id,sale_id,proposal_id,price_book_id,version,line_items,subtotal,
            discount_amount,discount_reason,vat_rate_basis_points,vat_amount,total_amount,valid_until)
           VALUES (:lead,:sale,:proposal,:book,:version,CAST(:lines AS jsonb),:subtotal,
                   :discount,:reason,:vat_rate,:vat,:total,:valid)
           RETURNING id,version,status,subtotal,discount_amount AS "discountAmount",
                     vat_rate_basis_points AS "vatRateBasisPoints",vat_amount AS "vatAmount",
                     total_amount AS "totalAmount",valid_until AS "validUntil",
                     created_at AS "createdAt" """,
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


# Trình báo giá để Admin kiểm tra phiên bản và chiết khấu.
@router.post("/sale/quotations/{quotation_id}/submit", response_model=ApiResponse)
def submit_quotation(quotation_id: UUID, principal: Sale, db: DB, request: Request) -> ApiResponse:
    row = query_one(
        db,
        """UPDATE metalift.commercial_quotations SET status='PENDING_APPROVAL',
                  submitted_at=clock_timestamp()
           WHERE id=:id AND sale_id=:sale AND status IN ('DRAFT','NEEDS_CHANGES')
             AND valid_until>=:today
           RETURNING id,status,version,total_amount AS "totalAmount",
                     submitted_at AS "submittedAt" """,
        {"id": quotation_id, "sale": principal.user_id, "today": datetime.now(UTC).date()},
    )
    if row is None:
        raise HTTPException(
            status_code=409, detail="Báo giá không còn ở trạng thái có thể trình duyệt."
        )
    db.commit()
    return success_response(data=row, settings=request.app.state.settings)


# Liệt kê báo giá để Admin phân công duyệt và Sale theo dõi.
@router.get("/quotations", response_model=ApiResponse)
def list_quotations(
    principal: Principal,
    db: DB,
    status: str | None = None,
) -> ApiResponse:
    if principal.role == "ADMIN" and principal.admin_scope == "GLOBAL":
        rows = query_many(
            db,
            """SELECT q.id,q.lead_id AS "leadId",q.sale_id AS "saleId",
                      l.full_name AS "customerName",
                      q.version,q.status,q.subtotal,q.discount_amount AS "discountAmount",
                      q.vat_amount AS "vatAmount",q.total_amount AS "totalAmount",
                      q.valid_until AS "validUntil",q.submitted_at AS "submittedAt"
               FROM metalift.commercial_quotations q JOIN metalift.leads l ON l.id=q.lead_id
               WHERE (CAST(:status AS text) IS NULL OR q.status=CAST(:status AS text))
               ORDER BY q.submitted_at DESC NULLS LAST,q.created_at DESC""",
            {"status": status},
        )
    elif principal.role == "SALE":
        rows = query_many(
            db,
            """SELECT q.id,q.lead_id AS "leadId",l.full_name AS "customerName",q.version,q.status,
                      q.subtotal,q.discount_amount AS "discountAmount",q.vat_amount AS "vatAmount",
                      q.total_amount AS "totalAmount",q.valid_until AS "validUntil",
                      q.submitted_at AS "submittedAt"
               FROM metalift.commercial_quotations q JOIN metalift.leads l ON l.id=q.lead_id
               WHERE q.sale_id=:sale
                 AND (CAST(:status AS text) IS NULL OR q.status=CAST(:status AS text))
               ORDER BY q.created_at DESC""",
            {"sale": principal.user_id, "status": status},
        )
    else:
        raise HTTPException(status_code=403, detail="Không được xem báo giá.")
    return success_response(data=rows)


# Đọc đầy đủ báo giá và thông tin Lead sau khi kiểm tra quyền Sale/Admin.
@router.get("/quotations/{quotation_id}", response_model=ApiResponse)
def get_quotation(quotation_id: UUID, principal: Principal, db: DB) -> ApiResponse:
    row = query_one(
        db,
        """SELECT q.id,q.lead_id AS "leadId",q.sale_id AS "saleId",l.full_name AS "customerName",
                  l.phone AS "customerPhone",l.address AS "customerAddress",q.version,q.status,
                  q.line_items AS "lineItems",q.subtotal,q.discount_amount AS "discountAmount",
                  q.discount_reason AS "discountReason",
                  q.vat_rate_basis_points AS "vatRateBasisPoints",
                  q.vat_amount AS "vatAmount",q.total_amount AS "totalAmount",
                  q.valid_until AS "validUntil",q.decision_reason AS "decisionReason",
                  q.created_at AS "createdAt",q.submitted_at AS "submittedAt",
                  q.decided_at AS "decidedAt",
                  q.accepted_at AS "acceptedAt"
           FROM metalift.commercial_quotations q
           JOIN metalift.leads l ON l.id=q.lead_id WHERE q.id=:id""",
        {"id": quotation_id},
    )
    if row is None:
        raise HTTPException(status_code=404, detail="Không tìm thấy báo giá.")
    if not (principal.role == "ADMIN" and principal.admin_scope == "GLOBAL") and (
        principal.role != "SALE" or row["saleId"] != principal.user_id
    ):
        raise HTTPException(status_code=403, detail="Không có quyền xem báo giá.")
    return success_response(data=row)


# Ghi quyết định Admin và tạo tác vụ dựng bản báo giá đã duyệt.
@router.post("/admin/quotations/{quotation_id}/decision", response_model=ApiResponse)
def decide_quotation(
    quotation_id: UUID,
    payload: QuotationDecision,
    principal: Admin,
    db: DB,
    request: Request,
) -> ApiResponse:
    if principal.admin_scope != "GLOBAL":
        raise HTTPException(status_code=403, detail="Chỉ Admin toàn hệ thống được duyệt báo giá.")
    status = {"APPROVE": "APPROVED", "REQUEST_CHANGES": "NEEDS_CHANGES", "REJECT": "REJECTED"}[
        payload.decision
    ]
    row = query_one(
        db,
        """UPDATE metalift.commercial_quotations SET status=:status,decision_reason=:reason,
                  decided_by=:actor,decided_at=clock_timestamp()
           WHERE id=:id AND status='PENDING_APPROVAL'
           RETURNING id,lead_id AS "leadId",sale_id AS "saleId",status,
                     total_amount AS "totalAmount",
                     decided_at AS "decidedAt" """,
        {
            "id": quotation_id,
            "status": status,
            "reason": (payload.reason or "").strip() or None,
            "actor": principal.user_id,
        },
    )
    if row is None:
        raise HTTPException(status_code=409, detail="Báo giá không còn chờ duyệt.")
    if status == "APPROVED":
        _queue_document(
            db,
            document_type="QUOTATION",
            parent_type="QUOTATION",
            parent_id=quotation_id,
            actor_id=principal.user_id,
            snapshot=_quotation_snapshot(db, quotation_id),
        )
    db.commit()
    return success_response(data=row, settings=request.app.state.settings)


# Ghi nhận khách hàng đồng ý báo giá đã được duyệt và còn hạn.
@router.post("/sale/quotations/{quotation_id}/acceptance", response_model=ApiResponse)
def accept_quotation(quotation_id: UUID, principal: Sale, db: DB, request: Request) -> ApiResponse:
    row = query_one(
        db,
        """UPDATE metalift.commercial_quotations SET status='ACCEPTED',
                  accepted_at=clock_timestamp(),accepted_by=:sale
           WHERE id=:id AND sale_id=:sale AND status IN ('APPROVED','SENT') AND valid_until>=:today
           RETURNING id,status,total_amount AS "totalAmount",accepted_at AS "acceptedAt" """,
        {"id": quotation_id, "sale": principal.user_id, "today": datetime.now(UTC).date()},
    )
    if row is None:
        raise HTTPException(status_code=409, detail="Báo giá chưa được duyệt hoặc đã hết hạn.")
    db.commit()
    return success_response(data=row, settings=request.app.state.settings)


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
        """SELECT company_name AS "companyName",company_address AS "companyAddress",
                  tax_code AS "taxCode",representative,bank_name AS "bankName",
                  bank_account_name AS "bankAccountName",
                  bank_account_number AS "bankAccountNumber"
           FROM metalift.commercial_profiles WHERE id=1""",
        {},
    )
    if profile is not None:
        snapshot = {**profile, **snapshot}
    version = query_one(
        db,
        """SELECT COALESCE(max(version),0)+1 AS version FROM metalift.commercial_documents
           WHERE parent_type=:type AND parent_id=:id AND document_type=:document_type""",
        {"type": parent_type, "id": parent_id, "document_type": document_type},
    )
    if version is None:
        raise HTTPException(status_code=500, detail="Không tạo được phiên bản tài liệu.")
    row = query_one(
        db,
        """INSERT INTO metalift.commercial_documents
           (document_type,parent_type,parent_id,version,snapshot,created_by)
           VALUES (:document_type,:parent_type,:parent_id,:version,CAST(:snapshot AS jsonb),:actor)
           RETURNING id,document_type AS "documentType",parent_type AS "parentType",
                     parent_id AS "parentId",version,status,created_at AS "createdAt" """,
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
        """SELECT q.id,q.version,q.line_items,q.subtotal,q.discount_amount,q.discount_reason,
                  q.vat_rate_basis_points,q.vat_amount,q.total_amount,q.valid_until,
                  l.full_name,l.phone,l.address
           FROM metalift.commercial_quotations q JOIN metalift.leads l ON l.id=q.lead_id
           WHERE q.id=:id""",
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
        """SELECT c.id,c.total_amount,c.sale_id,c.status,
                  cr.customer_name,cr.customer_address,cr.service_name
           FROM metalift.contracts c
           JOIN metalift.contract_creation_requests cr ON cr.id=c.request_id
           WHERE c.id=:id FOR UPDATE OF c""",
        {"id": contract_id},
    )
    if contract is None or contract["status"] != "SIGNED":
        return None
    existing = query_one(
        db,
        """SELECT id,contract_id AS "contractId",installment,
                  target_percent AS "targetPercent",cumulative_due AS "cumulativeDue",
                  amount,status,sequence_number AS "sequenceNumber"
           FROM metalift.commercial_payment_requests
           WHERE contract_id=:contract AND installment=:installment
             AND status IN ('DRAFT','ISSUED','SENT')
           ORDER BY sequence_number DESC LIMIT 1""",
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
        """SELECT COALESCE(sum(amount),0) AS amount
           FROM metalift.contract_payment_receipts
           WHERE contract_id=:contract AND installment=ANY(CAST(:installments AS text[]))
             AND confirmed_at IS NOT NULL""",
        {"contract": contract_id, "installments": receipt_installments},
    )
    pending = query_one(
        db,
        """SELECT COALESCE(sum(amount),0) AS amount
           FROM metalift.contract_payment_receipts
           WHERE contract_id=:contract AND installment=ANY(CAST(:installments AS text[]))
             AND confirmed_at IS NULL""",
        {"contract": contract_id, "installments": receipt_installments},
    )
    already_requested = query_one(
        db,
        """SELECT COALESCE(max(cumulative_due),0) AS amount
           FROM metalift.commercial_payment_requests
           WHERE contract_id=:contract AND status IN ('DRAFT','ISSUED','SENT')
             AND target_percent<=:target_percent
             AND (:only_installment IS FALSE OR installment=:installment)""",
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
        """SELECT COALESCE(max(sequence_number),0)+1 AS next_sequence
           FROM metalift.commercial_payment_requests
           WHERE contract_id=:contract AND installment=:installment""",
        {"contract": contract_id, "installment": installment},
    )
    if sequence is None:
        raise HTTPException(status_code=500, detail="Không tạo được số thứ tự đề nghị.")
    row = query_one(
        db,
        """INSERT INTO metalift.commercial_payment_requests
           (contract_id,site_id,installment,target_percent,cumulative_due,amount,
            sequence_number,created_by)
           VALUES (:contract,:site,:installment,:percent,:due,:amount,:sequence,:actor)
           RETURNING id,contract_id AS "contractId",site_id AS "siteId",installment,
                     target_percent AS "targetPercent",cumulative_due AS "cumulativeDue",
                     amount,status,sequence_number AS "sequenceNumber",
                     created_at AS "createdAt" """,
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
        """UPDATE metalift.commercial_payment_requests SET status='ISSUED',
                  issued_by=:actor,issued_at=clock_timestamp()
           WHERE id=:id AND status='DRAFT'
           RETURNING id,contract_id AS "contractId",installment,amount,status,
                     sequence_number AS "sequenceNumber" """,
        {"id": payment_request_id, "actor": actor_id},
    )
    if row is None:
        raise HTTPException(
            status_code=409, detail="Đề nghị thanh toán không còn ở trạng thái nháp."
        )
    request = query_one(
        db,
        """SELECT customer_name,customer_address,service_name
           FROM metalift.contract_creation_requests cr
           JOIN metalift.contracts c ON c.request_id=cr.id WHERE c.id=:contract""",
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
        """SELECT r.id,r.contract_id,r.installment,r.amount,r.payment_reference,
                  r.received_at,r.confirmed_at,c.sale_id,cr.customer_name,cr.customer_address,
                  cr.service_name
           FROM metalift.contract_payment_receipts r
           JOIN metalift.contracts c ON c.id=r.contract_id
           JOIN metalift.contract_creation_requests cr ON cr.id=c.request_id
           WHERE r.id=:id AND r.confirmed_at IS NOT NULL FOR UPDATE OF r""",
        {"id": receipt_id},
    )
    if receipt is None:
        raise HTTPException(status_code=409, detail="Khoản thu chưa được Kế toán xác nhận.")
    existing = query_one(
        db,
        """SELECT id,document_type AS "documentType",status,version
           FROM metalift.commercial_documents
           WHERE parent_type='PAYMENT_RECEIPT' AND parent_id=:id
             AND document_type='PAYMENT_RECEIPT' ORDER BY version DESC LIMIT 1""",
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
        """UPDATE metalift.contract_payment_receipts SET confirmation_document_id=:document
           WHERE id=:receipt AND confirmation_document_id IS NULL""",
        {"document": document["id"], "receipt": receipt_id},
    )
    return document


# Đóng các đề nghị đã gửi khi Kế toán đối soát đủ ngưỡng lũy kế.
def settle_payment_requests(db: Session, contract_id: UUID) -> None:
    execute_query(
        db,
        """UPDATE metalift.commercial_payment_requests pr SET status='SATISFIED'
           WHERE pr.contract_id=:contract AND pr.status='SENT'
             AND (SELECT COALESCE(sum(r.amount),0)
                  FROM metalift.contract_payment_receipts r
                  WHERE r.contract_id=pr.contract_id AND r.confirmed_at IS NOT NULL)
                 >= pr.cumulative_due""",
        {"contract": contract_id},
    )


# Liệt kê hồ sơ tài liệu liên quan đến báo giá Sale đang phụ trách.
@router.get("/quotations/{quotation_id}/documents", response_model=ApiResponse)
def list_quotation_documents(quotation_id: UUID, principal: Principal, db: DB) -> ApiResponse:
    quote = query_one(
        db,
        "SELECT sale_id,status FROM metalift.commercial_quotations WHERE id=:id",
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
        """SELECT id,document_type AS "documentType",version,status,
                  error_code AS "errorCode",created_at AS "createdAt",
                  completed_at AS "completedAt"
           FROM metalift.commercial_documents
           WHERE parent_type='QUOTATION' AND parent_id=:id ORDER BY version DESC""",
        {"id": quotation_id},
    )
    return success_response(data=rows)


# Tải Word/PDF sau khi xác minh quyền hồ sơ và khóa lưu trữ hợp lệ.
@router.get("/documents/{document_id}/files/{file_format}")
def download_commercial_document(
    document_id: UUID,
    file_format: Literal["docx", "pdf"],
    principal: Principal,
    db: DB,
    request: Request,
) -> FileResponse:
    row = query_one(
        db,
        """SELECT d.status,d.docx_storage_key,d.pdf_storage_key,
                  COALESCE(q.sale_id,p.sale_id,c.sale_id,contract_owner.sale_id,
                           receipt_owner.sale_id) AS "saleId"
           FROM metalift.commercial_documents d
           LEFT JOIN metalift.commercial_quotations q
             ON d.parent_type='QUOTATION' AND q.id=d.parent_id
           LEFT JOIN metalift.lift_proposals p
             ON d.parent_type='PROPOSAL' AND p.id=d.parent_id
           LEFT JOIN metalift.contracts c
             ON d.parent_type='CONTRACT' AND c.id=d.parent_id
           LEFT JOIN metalift.commercial_payment_requests pr
             ON d.parent_type='PAYMENT_REQUEST' AND pr.id=d.parent_id
           LEFT JOIN metalift.contracts contract_owner ON contract_owner.id=pr.contract_id
           LEFT JOIN metalift.contract_payment_receipts r
             ON d.parent_type='PAYMENT_RECEIPT' AND r.id=d.parent_id
           LEFT JOIN metalift.contracts receipt_owner ON receipt_owner.id=r.contract_id
           WHERE d.id=:id""",
        {"id": document_id},
    )
    if row is None:
        raise HTTPException(status_code=404, detail="Không tìm thấy tài liệu.")
    if not (principal.role == "ADMIN" and principal.admin_scope == "GLOBAL") and not (
        principal.role == "SALE" and row["saleId"] == principal.user_id
    ):
        raise HTTPException(status_code=403, detail="Không có quyền tải tài liệu.")
    if row["status"] != "READY":
        raise HTTPException(status_code=409, detail="Tài liệu chưa được sinh xong.")
    storage_key = row["docx_storage_key" if file_format == "docx" else "pdf_storage_key"]
    if not isinstance(storage_key, str) or not storage_key.isalnum():
        raise HTTPException(status_code=404, detail="Không tìm thấy tệp tài liệu.")
    path = (
        Path(request.app.state.settings.media_storage_root)
        / "commercial"
        / f"{storage_key}.{file_format}"
    )
    if not path.is_file():
        raise HTTPException(status_code=404, detail="Tệp tài liệu chưa có trên máy chủ.")
    media_type = (
        "application/vnd.openxmlformats-officedocument.wordprocessingml.document"
        if file_format == "docx"
        else "application/pdf"
    )
    return FileResponse(
        path,
        filename=f"metalift-{str(document_id)[:8]}.{file_format}",
        media_type=media_type,
        headers={"Cache-Control": "private, no-store", "X-Content-Type-Options": "nosniff"},
    )


# Đọc trạng thái tài liệu của Sale hoặc Admin được phép.
@router.get("/documents/{document_id}", response_model=ApiResponse)
def get_commercial_document(document_id: UUID, principal: Principal, db: DB) -> ApiResponse:
    row = query_one(
        db,
        """SELECT d.id,d.document_type AS "documentType",d.parent_type AS "parentType",
                  d.parent_id AS "parentId",d.version,d.status,d.error_code AS "errorCode",
                  d.created_at AS "createdAt",d.completed_at AS "completedAt",
                  COALESCE(q.sale_id,p.sale_id,c.sale_id,contract_owner.sale_id,
                           receipt_owner.sale_id) AS "saleId"
           FROM metalift.commercial_documents d
           LEFT JOIN metalift.commercial_quotations q
             ON d.parent_type='QUOTATION' AND q.id=d.parent_id
           LEFT JOIN metalift.lift_proposals p
             ON d.parent_type='PROPOSAL' AND p.id=d.parent_id
           LEFT JOIN metalift.contracts c
             ON d.parent_type='CONTRACT' AND c.id=d.parent_id
           LEFT JOIN metalift.commercial_payment_requests pr
             ON d.parent_type='PAYMENT_REQUEST' AND pr.id=d.parent_id
           LEFT JOIN metalift.contracts contract_owner ON contract_owner.id=pr.contract_id
           LEFT JOIN metalift.contract_payment_receipts r
             ON d.parent_type='PAYMENT_RECEIPT' AND r.id=d.parent_id
           LEFT JOIN metalift.contracts receipt_owner ON receipt_owner.id=r.contract_id
           WHERE d.id=:id""",
        {"id": document_id},
    )
    if row is None:
        raise HTTPException(status_code=404, detail="Không tìm thấy tài liệu.")
    if not (principal.role == "ADMIN" and principal.admin_scope == "GLOBAL") and not (
        principal.role == "SALE" and row["saleId"] == principal.user_id
    ):
        raise HTTPException(status_code=403, detail="Không có quyền xem tài liệu.")
    return success_response(data=row)


# Yêu cầu worker sinh lại tài liệu đang lỗi mà không tạo phiên bản trùng.
@router.post("/documents/{document_id}/retry", response_model=ApiResponse)
def retry_commercial_document(
    document_id: UUID, principal: Admin, db: DB, request: Request
) -> ApiResponse:
    if principal.admin_scope != "GLOBAL":
        raise HTTPException(
            status_code=403, detail="Chỉ Admin toàn hệ thống được thử lại tài liệu."
        )
    row = query_one(
        db,
        """UPDATE metalift.commercial_documents SET status='QUEUED',error_code=NULL,
                  completed_at=NULL,processing_started_at=NULL WHERE id=:id AND status='FAILED'
           RETURNING id,status,document_type AS "documentType" """,
        {"id": document_id},
    )
    if row is None:
        raise HTTPException(status_code=409, detail="Chỉ tài liệu lỗi mới được sinh lại.")
    db.commit()
    return success_response(data=row, settings=request.app.state.settings)


# Kiểm tra người dùng có quyền xem các đợt thu của hợp đồng hay không.
def _require_contract_finance_access(
    db: Session, principal: AuthenticatedPrincipal, contract_id: UUID
) -> dict[str, Any]:
    row = query_one(
        db,
        """SELECT id,sale_id,total_amount,status FROM metalift.contracts WHERE id=:id""",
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
            """SELECT user_id FROM metalift.staff_responsibilities
           WHERE user_id=:user AND responsibility='ACCOUNTING' AND revoked_at IS NULL""",
            {"user": principal.user_id},
        )
        is not None
    )
    if not can_read:
        raise HTTPException(status_code=403, detail="Không có quyền xem hồ sơ thanh toán.")
    return row


# Liệt kê hợp đồng đã ký để Sale và Kế toán mở các đề nghị thu.
@router.get("/contracts/commercial", response_model=ApiResponse)
def list_commercial_contracts(principal: Principal, db: DB) -> ApiResponse:
    is_global_admin = principal.role == "ADMIN" and principal.admin_scope == "GLOBAL"
    is_accounting = (
        query_one(
            db,
            """SELECT user_id FROM metalift.staff_responsibilities
           WHERE user_id=:user AND responsibility='ACCOUNTING' AND revoked_at IS NULL""",
            {"user": principal.user_id},
        )
        is not None
    )
    if is_global_admin or is_accounting:
        rows = query_many(
            db,
            """SELECT c.id,c.sale_id AS "saleId",c.project_id AS "projectId",
                      c.status,c.total_amount AS "totalAmount",
                      cr.customer_name AS "customerName",cr.service_name AS "serviceName"
               FROM metalift.contracts c
               JOIN metalift.contract_creation_requests cr ON cr.id=c.request_id
               WHERE c.status='SIGNED' ORDER BY c.updated_at DESC,c.id""",
            {},
        )
    elif principal.role == "SALE":
        rows = query_many(
            db,
            """SELECT c.id,c.sale_id AS "saleId",c.project_id AS "projectId",
                      c.status,c.total_amount AS "totalAmount",
                      cr.customer_name AS "customerName",cr.service_name AS "serviceName"
               FROM metalift.contracts c
               JOIN metalift.contract_creation_requests cr ON cr.id=c.request_id
               WHERE c.status='SIGNED' AND c.sale_id=:sale
               ORDER BY c.updated_at DESC,c.id""",
            {"sale": principal.user_id},
        )
    else:
        raise HTTPException(status_code=403, detail="Không được xem hồ sơ hợp đồng thương mại.")
    return success_response(data=rows)


# Trả danh sách đề nghị thu, trạng thái phát hành và số tiền từng mốc.
@router.get("/contracts/{contract_id}/payment-requests", response_model=ApiResponse)
def list_payment_requests(contract_id: UUID, principal: Principal, db: DB) -> ApiResponse:
    _require_contract_finance_access(db, principal, contract_id)
    rows = query_many(
        db,
        """SELECT id,contract_id AS "contractId",site_id AS "siteId",installment,
                  target_percent AS "targetPercent",cumulative_due AS "cumulativeDue",
                  amount,status,sequence_number AS "sequenceNumber",
                  sent_at AS "sentAt",evidence_refs AS "evidenceRefs",created_at AS "createdAt"
           FROM metalift.commercial_payment_requests WHERE contract_id=:contract
           ORDER BY created_at,sequence_number""",
        {"contract": contract_id},
    )
    return success_response(data=rows)


# Phát hành đề nghị sau khi Kế toán hoặc Admin toàn hệ thống đã kiểm tra.
@router.post("/payment-requests/{payment_request_id}/issue", response_model=ApiResponse)
def issue_payment_request_endpoint(
    payment_request_id: UUID, principal: Principal, db: DB, request: Request
) -> ApiResponse:
    is_global_admin = principal.role == "ADMIN" and principal.admin_scope == "GLOBAL"
    is_accounting = (
        query_one(
            db,
            """SELECT user_id FROM metalift.staff_responsibilities
           WHERE user_id=:user AND responsibility='ACCOUNTING' AND revoked_at IS NULL""",
            {"user": principal.user_id},
        )
        is not None
    )
    if not is_global_admin and not is_accounting:
        raise HTTPException(status_code=403, detail="Cần chức trách Kế toán để phát hành đề nghị.")
    row = query_one(
        db,
        """SELECT id,status FROM metalift.commercial_payment_requests WHERE id=:id FOR UPDATE""",
        {"id": payment_request_id},
    )
    if row is None:
        raise HTTPException(status_code=404, detail="Không tìm thấy đề nghị thanh toán.")
    if row["status"] == "DRAFT":
        result = issue_payment_request(db, payment_request_id, principal.user_id)
    elif row["status"] in {"ISSUED", "SENT", "SATISFIED"}:
        result = row
    else:
        raise HTTPException(status_code=409, detail="Đề nghị thanh toán đã bị hủy.")
    db.commit()
    return success_response(data=result, settings=request.app.state.settings)


# Ghi nhận kênh gửi và bằng chứng sau khi Sale thực sự chia sẻ tài liệu.
@router.post("/documents/{document_id}/delivery", response_model=ApiResponse, status_code=201)
def record_document_delivery(
    document_id: UUID,
    payload: DocumentDeliveryInput,
    principal: Sale,
    db: DB,
    request: Request,
) -> ApiResponse:
    document = query_one(
        db,
        """SELECT d.id,d.status,COALESCE(q.sale_id,p.sale_id,c.sale_id,owner.sale_id) AS "saleId"
           FROM metalift.commercial_documents d
           LEFT JOIN metalift.commercial_quotations q
             ON d.parent_type='QUOTATION' AND q.id=d.parent_id
           LEFT JOIN metalift.lift_proposals p
             ON d.parent_type='PROPOSAL' AND p.id=d.parent_id
           LEFT JOIN metalift.contracts c
             ON d.parent_type='CONTRACT' AND c.id=d.parent_id
           LEFT JOIN metalift.commercial_payment_requests pr
             ON d.parent_type='PAYMENT_REQUEST' AND pr.id=d.parent_id
           LEFT JOIN metalift.contracts owner ON owner.id=pr.contract_id
           LEFT JOIN metalift.contract_payment_receipts r
             ON d.parent_type='PAYMENT_RECEIPT' AND r.id=d.parent_id
           LEFT JOIN metalift.contracts receipt_owner ON receipt_owner.id=r.contract_id
           WHERE d.id=:id""",
        {"id": document_id},
    )
    if document is None:
        raise HTTPException(status_code=404, detail="Không tìm thấy tài liệu.")
    sale_id = document["saleId"]
    if sale_id is None:
        sale_id = query_one(
            db,
            """SELECT c.sale_id FROM metalift.commercial_documents d
               JOIN metalift.contract_payment_receipts r ON d.parent_id=r.id
               JOIN metalift.contracts c ON c.id=r.contract_id
               WHERE d.id=:id AND d.parent_type='PAYMENT_RECEIPT'""",
            {"id": document_id},
        )
        sale_id = sale_id["sale_id"] if sale_id else None
    if sale_id != principal.user_id:
        raise HTTPException(status_code=403, detail="Chỉ Sale phụ trách được ghi nhận đã gửi.")
    if document["status"] != "READY":
        raise HTTPException(status_code=409, detail="Cần chờ tài liệu sinh xong trước khi gửi.")
    if payload.evidenceRefs:
        evidence = query_one(
            db,
            """SELECT count(*) AS total FROM metalift.media_assets
               WHERE media_ref=ANY(CAST(:refs AS text[])) AND owner_user_id=:sale""",
            {"refs": payload.evidenceRefs, "sale": principal.user_id},
        )
        if evidence is None or int(evidence["total"]) != len(payload.evidenceRefs):
            raise HTTPException(status_code=422, detail="Bằng chứng gửi cần thuộc Sale hiện tại.")
    row = query_one(
        db,
        """INSERT INTO metalift.commercial_document_deliveries
           (document_id,sale_id,channel,external_reference,evidence_refs,delivered_at)
           VALUES (:document,:sale,:channel,:reference,CAST(:evidence AS jsonb),:delivered)
           RETURNING id,document_id AS "documentId",channel,
                     external_reference AS "externalReference",evidence_refs AS "evidenceRefs",
                     delivered_at AS "deliveredAt" """,
        {
            "document": document_id,
            "sale": principal.user_id,
            "channel": payload.channel,
            "reference": payload.externalReference,
            "evidence": json.dumps(payload.evidenceRefs),
            "delivered": payload.deliveredAt.astimezone(UTC),
        },
    )
    db.commit()
    return success_response(data=row, settings=request.app.state.settings)
