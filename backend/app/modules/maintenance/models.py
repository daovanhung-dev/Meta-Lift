"""Dữ liệu của bảo trì."""

from datetime import date, datetime
from uuid import UUID

from pydantic import BaseModel, ConfigDict, Field, field_validator, model_validator


# Giữ chu kỳ bảo trì cố định hai tháng theo QT-KT-01.
class Plan(BaseModel):
    model_config = ConfigDict(extra="forbid")
    technicianId: UUID


# Ghi một hạng mục trong mẫu BM-11 đã được TP Kỹ thuật duyệt.
class MaintenanceChecklistItem(BaseModel):
    model_config = ConfigDict(extra="forbid", str_strip_whitespace=True)

    item: str = Field(min_length=1, max_length=500)
    completed: bool
    notes: str = Field(default="", max_length=2000)


# Ghi kết quả BM-11, chữ ký hai bên và đủ năm ảnh hiện trạng.
class Result(BaseModel):
    model_config = ConfigDict(extra="forbid", str_strip_whitespace=True)
    notes: str = Field(min_length=1, max_length=4000)
    templateId: UUID
    performedAt: datetime | None = None
    checklist: list[MaintenanceChecklistItem] = Field(min_length=1, max_length=10)
    homeownerName: str = Field(min_length=1, max_length=255)
    homeownerSignatureRef: str = Field(min_length=1, max_length=512)
    technicianSignatureRef: str = Field(min_length=1, max_length=512)
    photos: dict[str, str]
    nextScheduledAt: date | None = None
    nextScheduleReason: str | None = Field(default=None, max_length=4000)

    # Kiểm tra ngày có múi giờ (nếu truyền), checklist không trùng và ảnh đủ năm vị trí.
    @model_validator(mode="after")
    def validate_result(self) -> "Result":
        if self.performedAt is not None and (
            self.performedAt.tzinfo is None or self.performedAt.utcoffset() is None
        ):
            raise ValueError("performedAt phải có múi giờ.")
        if len({item.item.casefold() for item in self.checklist}) != len(self.checklist):
            raise ValueError("BM-11 không được có hạng mục trùng.")
        required_photos = {"machineRoom", "carTop", "pit", "doors", "cabin"}
        if set(self.photos) != required_photos or any(
            not self.photos[name].strip() for name in required_photos
        ):
            raise ValueError("BM-11 cần ảnh phòng máy, nóc thang, pit, cửa và cabin.")
        if self.nextScheduleReason is not None and not self.nextScheduleReason.strip():
            raise ValueError("Lý do đổi lịch lần sau không được để trống.")
        return self


# Kiểm tra mức hài lòng và chuẩn hóa nhận xét khi khách đánh giá bảo trì.
class ServiceFeedbackRequest(BaseModel):
    model_config = ConfigDict(extra="forbid", populate_by_name=True)

    rating: int = Field(ge=1, le=5)
    comment: str | None = Field(default=None, max_length=2000)

    # Cắt khoảng trắng dư và chuyển nhận xét rỗng thành null.
    @field_validator("comment")
    @classmethod
    def normalize_comment(cls, value: str | None) -> str | None:
        if value is None:
            return None
        cleaned = value.strip()
        if len(cleaned) > 2000:
            raise ValueError("comment không được vượt quá 2.000 ký tự.")
        return cleaned or None


# Cập nhật lịch hẹn kèm lý do và giữ lịch sử thay đổi.
class Reschedule(BaseModel):
    model_config = ConfigDict(extra="forbid", str_strip_whitespace=True)

    scheduledAt: date
    reason: str = Field(min_length=10, max_length=4000)
