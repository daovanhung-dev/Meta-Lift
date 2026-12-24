"""Request và response data cho API bắt đầu đăng ký Customer."""

import re

from pydantic import BaseModel, ConfigDict, Field, SecretStr, field_validator


# Kiểm tra dữ liệu đăng ký và che password khi biểu diễn request.
class StartRegistrationRequest(BaseModel):
    model_config = ConfigDict(extra="forbid", populate_by_name=True)

    fullName: str = Field(min_length=1, max_length=120)
    phone: str = Field(min_length=9, max_length=16)
    password: SecretStr = Field(min_length=12, max_length=1024)

    # Trim tên và từ chối tên chỉ có khoảng trắng.
    @field_validator("fullName")
    @classmethod
    def normalize_full_name(cls, value: str) -> str:
        cleaned = value.strip()
        if not cleaned:
            raise ValueError("fullName không được để trống.")
        if len(cleaned) > 120:
            raise ValueError("fullName không được vượt quá 120 ký tự.")
        return cleaned

    # Chỉ nhận số điện thoại E.164 đã chuẩn hóa.
    @field_validator("phone")
    @classmethod
    def validate_phone(cls, value: str) -> str:
        if re.fullmatch(r"\+[1-9][0-9]{7,14}", value) is None:
            raise ValueError("phone phải đúng định dạng E.164.")
        return value
