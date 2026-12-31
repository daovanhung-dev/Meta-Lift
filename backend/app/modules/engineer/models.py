"""Dữ liệu của nghiệp vụ kỹ thuật."""

from datetime import UTC, date, datetime, timedelta
from decimal import Decimal
from typing import Literal
from uuid import UUID
from zoneinfo import ZoneInfo

from pydantic import BaseModel, ConfigDict, Field, model_validator

from app.core.config import Settings


# Kiểm tra lịch khảo sát mới của một Project được phân công.
class VisitScheduleCreate(BaseModel):
    model_config = ConfigDict(extra="forbid", populate_by_name=True)

    site_id: UUID = Field(alias="siteId")
    scheduled_at: datetime = Field(alias="scheduledAt")
    purpose: Literal["INITIAL_SURVEY", "PIT", "CONSTRUCTION_CHECK"]

    # Từ chối lịch thiếu offset hoặc thời điểm không còn ở tương lai.
    @model_validator(mode="after")
    def validate_schedule(self) -> "VisitScheduleCreate":
        if self.scheduled_at.tzinfo is None or self.scheduled_at.utcoffset() is None:
            raise ValueError("scheduledAt phải có UTC offset.")
        if self.scheduled_at <= datetime.now(UTC):
            raise ValueError("scheduledAt phải ở tương lai.")
        return self


# Kiểm tra yêu cầu đổi hoặc hủy một lịch khảo sát đang hoạt động.
class ScheduleChangeCreate(BaseModel):
    model_config = ConfigDict(extra="forbid", populate_by_name=True)

    requested_action: Literal["RESCHEDULE", "CANCEL"] = Field(alias="requestedAction")
    reason: str = Field(min_length=1, max_length=2000)
    requested_datetime: datetime | None = Field(default=None, alias="requestedDateTime")

    # Bảo đảm thời điểm đổi lịch chỉ có offset và không nằm trong quá khứ.
    @model_validator(mode="after")
    def validate_change(self) -> "ScheduleChangeCreate":
        self.reason = self.reason.strip()
        if not self.reason:
            raise ValueError("reason không được rỗng.")
        if self.requested_action == "RESCHEDULE":
            if self.requested_datetime is None:
                raise ValueError("requestedDateTime bắt buộc khi đổi lịch.")
            if (
                self.requested_datetime.tzinfo is None
                or self.requested_datetime.utcoffset() is None
            ):
                raise ValueError("requestedDateTime phải có UTC offset.")
            if self.requested_datetime <= datetime.now(UTC):
                raise ValueError("requestedDateTime phải ở tương lai.")
        elif self.requested_datetime is not None:
            raise ValueError("requestedDateTime chỉ gửi khi đổi lịch.")
        return self


# Kiểm tra thời điểm ghi nhận Kỹ thuật đến công trình.
class SiteVisitCreate(BaseModel):
    model_config = ConfigDict(extra="forbid", populate_by_name=True)

    visited_at: datetime | None = Field(default=None, alias="visitedAt")

    # Bảo đảm visitedAt có timezone nếu client cung cấp.
    @model_validator(mode="after")
    def validate_visit_time(self) -> "SiteVisitCreate":
        if self.visited_at is not None and (
            self.visited_at.tzinfo is None or self.visited_at.utcoffset() is None
        ):
            raise ValueError("visitedAt phải có UTC offset.")
        return self


# Kiểm tra nội dung liên hệ do Kỹ thuật thực sự thực hiện.
class TechnicalContactCreate(BaseModel):
    model_config = ConfigDict(extra="forbid", populate_by_name=True)

    channel: Literal["IN_APP_CALL", "PHONE", "MESSAGE", "OTHER"]
    via_app: bool = Field(alias="viaApp")
    occurred_at: datetime = Field(alias="occurredAt")
    connected: bool
    audio_ref: str | None = Field(default=None, alias="audioRef", max_length=512)

    # Chỉ chấp nhận thời điểm hợp lệ và quy tắc call khi có audio reference.
    @model_validator(mode="after")
    def validate_contact(self) -> "TechnicalContactCreate":
        if self.occurred_at.tzinfo is None or self.occurred_at.utcoffset() is None:
            raise ValueError("occurredAt phải có UTC offset.")
        tolerance = timedelta(seconds=Settings.constants.client_clock_skew_tolerance_seconds)
        if self.occurred_at > datetime.now(UTC) + tolerance:
            raise ValueError("occurredAt không được ở tương lai.")
        return self


# Kiểm tra bằng chứng GPS hoặc lý do GPS không khả dụng.
class LocationCheckCreate(BaseModel):
    model_config = ConfigDict(extra="forbid", populate_by_name=True)

    captured_at: datetime | None = Field(default=None, alias="capturedAt")
    latitude: float | None = Field(default=None, ge=-90, le=90)
    longitude: float | None = Field(default=None, ge=-180, le=180)
    accuracy_meters: Decimal | None = Field(default=None, alias="accuracyMeters", ge=0)
    gps_unavailable_reason: str | None = Field(
        default=None, alias="gpsUnavailableReason", max_length=1000
    )
    technician_confirmed_unavailable: bool = Field(
        default=False, alias="technicianConfirmedUnavailable"
    )

    # Kiểm tra tọa độ theo cặp và xác nhận khi GPS thiếu/kém chính xác.
    @model_validator(mode="after")
    def validate_location_evidence(self) -> "LocationCheckCreate":
        if (self.latitude is None) != (self.longitude is None):
            raise ValueError("latitude và longitude phải cùng có hoặc cùng null.")
        has_coordinates = self.latitude is not None and self.longitude is not None
        if has_coordinates:
            if self.captured_at is None or self.accuracy_meters is None:
                raise ValueError("GPS cần capturedAt và accuracyMeters.")
            if self.captured_at.tzinfo is None or self.captured_at.utcoffset() is None:
                raise ValueError("capturedAt phải có UTC offset.")
            low_accuracy = self.accuracy_meters > Settings.constants.gps_max_distance_meters
            reason = self.gps_unavailable_reason.strip() if self.gps_unavailable_reason else None
            if low_accuracy:
                if not reason or not self.technician_confirmed_unavailable:
                    raise ValueError("GPS có độ chính xác kém cần lý do và xác nhận của Kỹ thuật.")
                self.gps_unavailable_reason = reason
            elif reason is not None or self.technician_confirmed_unavailable:
                raise ValueError("Không gửi lý do GPS không khả dụng khi độ chính xác đạt yêu cầu.")
            return self
        reason = self.gps_unavailable_reason.strip() if self.gps_unavailable_reason else None
        if not reason or not self.technician_confirmed_unavailable:
            raise ValueError("GPS thiếu/kém cần lý do và xác nhận của Kỹ thuật.")
        self.gps_unavailable_reason = reason
        return self


# Mô tả một phép đo thực tế có tên, giá trị và đơn vị do kỹ thuật nhập.
class MeasurementInput(BaseModel):
    model_config = ConfigDict(extra="forbid")

    name: str = Field(min_length=1, max_length=255)
    value: Decimal
    unit: str = Field(min_length=1, max_length=64)

    # Chuẩn hóa tên và unit mà không áp đặt ngưỡng kỹ thuật.
    @model_validator(mode="after")
    def normalize_measurement(self) -> "MeasurementInput":
        self.name = self.name.strip()
        self.unit = self.unit.strip()
        if not self.name or not self.unit or not self.value.is_finite():
            raise ValueError("Measurement cần tên, đơn vị và giá trị hữu hạn.")
        return self


# Kiểm tra hiện trạng công trình ghi từ SiteVisit.
class SiteConditionCreate(BaseModel):
    model_config = ConfigDict(extra="forbid", populate_by_name=True)

    measurements: list[MeasurementInput] = Field(min_length=1, max_length=100)
    condition_notes: str = Field(alias="conditionNotes", min_length=1, max_length=10000)

    # Chuẩn hóa ghi chú và không cho danh sách đo trống.
    @model_validator(mode="after")
    def normalize_condition(self) -> "SiteConditionCreate":
        self.condition_notes = self.condition_notes.strip()
        if not self.condition_notes:
            raise ValueError("conditionNotes không được rỗng.")
        return self


# Kiểm tra báo cáo OH do Kỹ thuật lập sau SiteVisit được công nhận.
class ConstructionReportCreate(BaseModel):
    model_config = ConfigDict(extra="forbid", populate_by_name=True)

    oh_completed_at: datetime = Field(alias="ohCompletedAt")
    report_content: str = Field(alias="reportContent", min_length=1, max_length=20000)

    # Yêu cầu mốc OH có offset và không nằm sau thời điểm hiện tại.
    @model_validator(mode="after")
    def validate_report(self) -> "ConstructionReportCreate":
        if self.oh_completed_at.tzinfo is None or self.oh_completed_at.utcoffset() is None:
            raise ValueError("ohCompletedAt phải có UTC offset.")
        tolerance = timedelta(seconds=Settings.constants.client_clock_skew_tolerance_seconds)
        if self.oh_completed_at > datetime.now(UTC) + tolerance:
            raise ValueError("ohCompletedAt không được ở tương lai.")
        self.report_content = self.report_content.strip()
        if not self.report_content:
            raise ValueError("reportContent không được rỗng.")
        return self


# Kiểm tra ngày bắt đầu và số ngày thỏa thuận lắp đặt.
class InstallationAgreement(BaseModel):
    model_config = ConfigDict(extra="forbid", populate_by_name=True)

    agreed_start: date = Field(alias="agreedStart")
    agreed_days: int = Field(alias="agreedDays", gt=0, le=3650)

    # Không nhận ngày thỏa thuận trước ngày hiện tại tại múi giờ nghiệp vụ.
    @model_validator(mode="after")
    def validate_agreement_date(self) -> "InstallationAgreement":
        business_timezone = ZoneInfo(Settings.constants.business_timezone)
        if self.agreed_start < datetime.now(business_timezone).date():
            raise ValueError("agreedStart không được trước ngày hiện tại.")
        return self


# Kiểm tra nhật ký tiến độ lắp đặt không rỗng.
class InstallationProgressCreate(BaseModel):
    model_config = ConfigDict(extra="forbid", populate_by_name=True)

    details: str = Field(min_length=1, max_length=10000)

    # Chuẩn hóa nội dung tiến độ để không lưu chuỗi trắng.
    @model_validator(mode="after")
    def normalize_details(self) -> "InstallationProgressCreate":
        self.details = self.details.strip()
        if not self.details:
            raise ValueError("details không được rỗng.")
        return self


# Nhận danh sách bằng chứng ảnh tùy chọn khi hoàn tất một checklist item lắp đặt.
class ChecklistItemCompletionRequest(BaseModel):
    model_config = ConfigDict(extra="forbid", populate_by_name=True)

    evidence_refs: list[str] = Field(default_factory=list, alias="evidenceRefs", max_length=20)

    # Chuẩn hóa và loại bỏ mã bằng chứng trùng lặp hoặc rỗng.
    @model_validator(mode="after")
    def normalize_evidence(self) -> "ChecklistItemCompletionRequest":
        cleaned = [ref.strip() for ref in self.evidence_refs if ref.strip()]
        if len(cleaned) != len(set(cleaned)):
            raise ValueError("evidenceRefs không được trùng lặp.")
        self.evidence_refs = cleaned
        return self
