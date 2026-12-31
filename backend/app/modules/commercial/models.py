"""Dữ liệu đầu vào dùng chung của hồ sơ thương mại."""

from datetime import UTC, date, datetime, timedelta
from decimal import Decimal
from typing import Literal
from uuid import UUID

from pydantic import BaseModel, ConfigDict, Field, model_validator

from app.core.config import Settings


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


# Nhận thông tin pháp nhân và liên hệ chân trang do Admin cấu hình (không lưu tài khoản ngân hàng).
class CommercialProfileInput(BaseModel):
    model_config = ConfigDict(extra="forbid", str_strip_whitespace=True)

    companyName: str = Field(min_length=1, max_length=255)
    companyAddress: str = Field(min_length=1, max_length=4000)
    taxCode: str = Field(default="", max_length=32)
    representative: str = Field(default="", max_length=255)
    contactInfo: str = Field(default="", max_length=500)
    bankName: str = Field(default="", max_length=255)
    bankAccountName: str = Field(default="", max_length=255)
    bankAccountNumber: str = Field(default="", max_length=64)
