"""Mô hình dữ liệu cho API khách hàng tự đăng ký tài khoản."""

from datetime import UTC, datetime

from pydantic import BaseModel, ConfigDict, Field, SecretStr, field_validator

from app.core.config import Settings
from app.modules.guest.api_gu01_register_customer.validate import (
    normalize_customer_phone,
    normalize_customer_username,
)


# Nhận biểu mẫu tự đăng ký từ khách hàng chưa đăng nhập.
class CustomerRegistrationRequest(BaseModel):
    model_config = ConfigDict(extra="forbid", populate_by_name=True, str_strip_whitespace=True)

    full_name: str = Field(alias="fullName", min_length=1, max_length=255)
    birth_year: int = Field(alias="birthYear", ge=1900)
    phone: str = Field(min_length=9, max_length=20)
    username: str = Field(min_length=3, max_length=100)
    password: SecretStr

    # Đảm bảo năm sinh không vượt quá năm hiện tại theo UTC.
    @field_validator("birth_year")
    @classmethod
    def validate_birth_year(cls, value: int) -> int:
        current_year = datetime.now(UTC).year
        if value >= current_year:
            raise ValueError(f"Năm sinh phải nhỏ hơn {current_year}.")
        return value

    # Chuẩn hóa số điện thoại Việt Nam hoặc quốc tế về E.164.
    @field_validator("phone")
    @classmethod
    def validate_phone(cls, value: str) -> str:
        return normalize_customer_phone(value)

    # Chuẩn hóa tên tài khoản đăng nhập về chữ thường hợp lệ.
    @field_validator("username")
    @classmethod
    def validate_username(cls, value: str) -> str:
        return normalize_customer_username(value)

    # Đảm bảo mật khẩu đạt độ dài tối thiểu và không toàn khoảng trắng.
    @field_validator("password")
    @classmethod
    def validate_password(cls, value: SecretStr) -> SecretStr:
        raw = value.get_secret_value()
        min_len = Settings.constants.guest_password_min_length
        if not raw.strip() or not (min_len <= len(raw) <= 1024):
            raise ValueError(f"Mật khẩu phải từ {min_len} đến 1024 ký tự.")
        return value
