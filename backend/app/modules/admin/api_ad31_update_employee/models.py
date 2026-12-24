"""Request và response cho cập nhật nhân viên."""

from datetime import datetime
from typing import Literal
from uuid import UUID

from pydantic import BaseModel, ConfigDict, Field, field_validator, model_validator

from app.modules.auth.api_au01_login.validate import normalize_identifier


# Định nghĩa các trường có thể cập nhật mà không cho phép mass assignment.
class UpdateEmployeeRequest(BaseModel):
    model_config = ConfigDict(extra="forbid")

    displayName: str | None = Field(default=None, min_length=1, max_length=255)
    username: str | None = Field(default=None, max_length=100)
    phone: str | None = Field(default=None, max_length=16)
    isActive: bool | None = None
    reason: str | None = Field(default=None, max_length=1000)

    # Chuẩn hóa tên nhân viên và từ chối tên chỉ gồm khoảng trắng.
    @field_validator("displayName")
    @classmethod
    def normalize_display_name(cls, value: str | None) -> str | None:
        if value is None:
            return None
        cleaned = value.strip()
        if not cleaned:
            raise ValueError("Tên hiển thị không được để trống.")
        return cleaned

    # Chuẩn hóa username theo quy tắc đăng nhập hiện hành.
    @field_validator("username")
    @classmethod
    def normalize_username(cls, value: str | None) -> str | None:
        if value is None:
            return None
        normalized = normalize_identifier(value)
        if normalized.startswith("+"):
            raise ValueError("Username không được là số điện thoại.")
        return normalized

    # Chuẩn hóa số điện thoại về định dạng E.164.
    @field_validator("phone")
    @classmethod
    def normalize_phone(cls, value: str | None) -> str | None:
        if value is None:
            return None
        normalized = normalize_identifier(value)
        if not normalized.startswith("+"):
            raise ValueError("Số điện thoại phải là số hợp lệ.")
        return normalized

    # Yêu cầu có ít nhất một field nghiệp vụ trong request.
    @model_validator(mode="after")
    def require_change(self) -> "UpdateEmployeeRequest":
        if not (self.model_fields_set - {"reason"}):
            raise ValueError("Cần cung cấp ít nhất một trường cần cập nhật.")
        if "isActive" in self.model_fields_set and self.isActive is None:
            raise ValueError("isActive không được là null.")
        if "displayName" in self.model_fields_set and self.displayName is None:
            raise ValueError("displayName không được là null.")
        if self.reason is not None:
            self.reason = self.reason.strip()
            if not self.reason:
                raise ValueError("reason không được để trống.")
        return self


# Mô tả kết quả cập nhật account không chứa thông tin xác thực.
class EmployeeUpdated(BaseModel):
    employeeId: UUID
    displayName: str
    role: Literal["SALE", "TECHNICIAN"]
    username: str | None
    phone: str | None
    isActive: bool
    updatedAt: datetime
    sessionsRevoked: int
