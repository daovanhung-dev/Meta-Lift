"""Dữ liệu đầu vào và kết quả đăng nhập."""

from pydantic import BaseModel, ConfigDict, Field, SecretStr, field_validator

from app.modules.auth.api_au01_login.validate import normalize_identifier


# Khai báo request đăng nhập và che mật khẩu khi biểu diễn đối tượng.
class LoginRequest(BaseModel):
    model_config = ConfigDict(extra="forbid")
    identifier: str = Field(min_length=1, max_length=128)
    password: SecretStr = Field(min_length=1, max_length=1024)

    # Chuẩn hóa định danh trước khi truy vấn tài khoản.
    @field_validator("identifier")
    @classmethod
    def validate_identifier(cls, value: str) -> str:
        return normalize_identifier(value)


# Mô tả thông tin công khai của tài khoản đã xác thực.
class LoginUser(BaseModel):
    id: str
    displayName: str
    role: str


# Mô tả dữ liệu đăng nhập trả về cặp token và thông tin người dùng.
class LoginData(BaseModel):
    accessToken: str
    refreshToken: str
    tokenType: str = "Bearer"
    expiresIn: int
    refreshExpiresIn: int
    user: LoginUser
