"""Request và response cho thao tác tạo nhân viên."""

from datetime import datetime
from typing import Literal
from uuid import UUID

from pydantic import BaseModel, ConfigDict, Field, SecretStr, field_validator, model_validator

from app.modules.auth.api_au01_login.validate import normalize_identifier


# Định nghĩa request tạo account nhân viên và che mật khẩu khi biểu diễn.
class CreateEmployeeRequest(BaseModel):
    model_config = ConfigDict(extra="forbid")

    displayName: str = Field(min_length=1, max_length=255)
    role: Literal["SALE", "TECHNICIAN"]
    password: SecretStr = Field(min_length=12, max_length=1024)
    username: str | None = Field(default=None, max_length=100)
    phone: str | None = Field(default=None, max_length=16)

    # Chuẩn hóa tên hiển thị và từ chối giá trị chỉ có khoảng trắng.
    @field_validator("displayName")
    @classmethod
    def validate_display_name(cls, value: str) -> str:
        cleaned = value.strip()
        if not cleaned:
            raise ValueError("Tên hiển thị không được để trống.")
        return cleaned

    # Chuẩn hóa username theo cùng quy tắc đăng nhập hiện tại.
    @field_validator("username")
    @classmethod
    def validate_username(cls, value: str | None) -> str | None:
        if value is None:
            return None
        normalized = normalize_identifier(value)
        if normalized.startswith("+"):
            raise ValueError("Username không được là số điện thoại.")
        return normalized

    # Chuẩn hóa phone về E.164 để khớp schema đăng nhập.
    @field_validator("phone")
    @classmethod
    def validate_phone(cls, value: str | None) -> str | None:
        if value is None:
            return None
        normalized = normalize_identifier(value)
        if not normalized.startswith("+"):
            raise ValueError("Số điện thoại phải là số hợp lệ.")
        return normalized

    # Bắt buộc có username hoặc phone làm định danh đăng nhập.
    @model_validator(mode="after")
    def require_login_identifier(self) -> "CreateEmployeeRequest":
        if self.username is None and self.phone is None:
            raise ValueError("Cần cung cấp username hoặc phone.")
        return self


# Mô tả các trường công khai sau khi account nhân viên được tạo.
class EmployeeCreated(BaseModel):
    employeeId: UUID
    displayName: str
    role: Literal["SALE", "TECHNICIAN"]
    username: str | None
    phone: str | None
    isActive: bool
    createdAt: datetime
