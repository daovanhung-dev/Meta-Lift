"""Model request và response cho API Admin."""

from typing import Literal

from pydantic import BaseModel, ConfigDict, Field, model_validator


# Kiểm tra request contract decision và điều kiện bắt buộc của trường lý do.
class ContractDecisionRequest(BaseModel):
    model_config = ConfigDict(extra="forbid")

    decision: Literal["APPROVE", "REJECT", "REQUEST_CHANGES"]
    reason: str | None = Field(default=None, max_length=4000)

    # Chuẩn hóa lý do để command ghi giá trị nhất quán.
    @model_validator(mode="after")
    def normalize_reason(self) -> "ContractDecisionRequest":
        if self.reason is not None:
            self.reason = self.reason.strip() or None
        return self
