"""Mô hình dữ liệu cho API Admin quyết định yêu cầu tự đăng ký khách hàng."""

from typing import Literal
from uuid import UUID

from pydantic import BaseModel, ConfigDict, Field, model_validator


# Nhận quyết định duyệt (kèm Sale phân công) hoặc từ chối (kèm lý do).
class CustomerRegistrationDecisionRequest(BaseModel):
    model_config = ConfigDict(extra="forbid", populate_by_name=True, str_strip_whitespace=True)

    decision: Literal["APPROVE", "REJECT"]
    sale_id: UUID | None = Field(default=None, alias="saleId")
    reason: str | None = Field(default=None, max_length=1000)

    # Kiểm tra ràng buộc bắt buộc tương ứng từng loại quyết định.
    @model_validator(mode="after")
    def validate_decision(self) -> "CustomerRegistrationDecisionRequest":
        if self.decision == "APPROVE" and self.sale_id is None:
            raise ValueError("Cần chọn Sale phụ trách khi duyệt yêu cầu đăng ký.")
        if self.decision == "REJECT" and len((self.reason or "").strip()) < 5:
            raise ValueError("Cần nhập lý do từ chối tối thiểu 5 ký tự.")
        return self
