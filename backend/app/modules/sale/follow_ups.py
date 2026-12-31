"""Các API quản lý lịch chăm sóc lại (follow-up) của Sale."""

from datetime import UTC, datetime
from typing import Literal
from uuid import UUID

from pydantic import BaseModel, ConfigDict, Field, model_validator


# Kiểm tra dữ liệu tạo lịch hẹn chăm sóc lại cho một Lead thuộc Sale.
class CreateFollowUpRequest(BaseModel):
    model_config = ConfigDict(extra="forbid", populate_by_name=True)

    scheduled_at: datetime = Field(alias="scheduledAt")
    purpose: str = Field(min_length=1, max_length=2000)

    # Bảo đảm thời gian hẹn có UTC offset và nằm ở tương lai.
    @model_validator(mode="after")
    def validate_follow_up(self) -> "CreateFollowUpRequest":
        self.purpose = self.purpose.strip()
        if not self.purpose:
            raise ValueError("Mục đích chăm sóc lại không được rỗng.")
        if self.scheduled_at.tzinfo is None or self.scheduled_at.utcoffset() is None:
            raise ValueError("scheduledAt phải có UTC offset.")
        if self.scheduled_at <= datetime.now(UTC):
            raise ValueError("scheduledAt phải nằm ở tương lai.")
        return self


# Kiểm tra cập nhật trạng thái hoàn thành hoặc hủy lịch chăm sóc lại.
class UpdateFollowUpRequest(BaseModel):
    model_config = ConfigDict(extra="forbid", populate_by_name=True)

    status: Literal["COMPLETED", "CANCELLED"]
    reason: str | None = Field(default=None, max_length=2000)
    related_communication_id: UUID | None = Field(default=None, alias="relatedCommunicationId")

    # Chuẩn hóa lý do nếu có trước khi ghi lịch sử thay đổi.
    @model_validator(mode="after")
    def normalize_reason(self) -> "UpdateFollowUpRequest":
        if self.reason is not None:
            self.reason = self.reason.strip() or None
        return self
