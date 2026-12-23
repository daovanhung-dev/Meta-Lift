"""Request and response models for refresh-token rotation."""

from pydantic import BaseModel, ConfigDict, Field, SecretStr


# Khai báo request chỉ nhận refresh token và che giá trị khi biểu diễn đối tượng.
class RefreshRequest(BaseModel):
    model_config = ConfigDict(extra="forbid")

    refreshToken: SecretStr = Field(min_length=1, max_length=256)


# Mô tả cặp token mới được cấp sau khi refresh thành công.
class RefreshData(BaseModel):
    accessToken: str
    refreshToken: str
    tokenType: str = "Bearer"
    expiresIn: int
    refreshExpiresIn: int
