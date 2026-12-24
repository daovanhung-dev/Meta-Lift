"""Model request và response cho API Admin."""

from typing import Literal

from pydantic import BaseModel, ConfigDict, Field, model_validator

from app.modules.admin.shared import OffsetDateTime


# Mô tả lịch thay thế được yêu cầu khi Admin duyệt đổi lịch.
class ReplacementSchedule(BaseModel):
    model_config = ConfigDict(extra="forbid")

    scheduledAt: OffsetDateTime | None = None
    purpose: Literal["INITIAL_SURVEY", "PIT", "CONSTRUCTION_CHECK"] | None = None

    # Để service trả business code schedule cho các trường lịch còn thiếu.
    @model_validator(mode="after")
    def retain_partial_schedule(self) -> "ReplacementSchedule":
        return self


# Kiểm tra command duyệt, từ chối hoặc yêu cầu hủy lịch.
class ScheduleDecisionRequest(BaseModel):
    model_config = ConfigDict(extra="forbid")

    decision: Literal["APPROVE", "REJECT"]
    reason: str | None = Field(default=None, max_length=4000)
    replacementSchedule: ReplacementSchedule | None = None

    # Không nhận lịch thay thế với lệnh từ chối theo contract.
    @model_validator(mode="after")
    def reject_unexpected_replacement(self) -> "ScheduleDecisionRequest":
        if self.decision == "REJECT" and self.replacementSchedule is not None:
            raise ValueError("Không gửi replacementSchedule khi từ chối.")
        return self
