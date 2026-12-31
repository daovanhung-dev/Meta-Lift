from pydantic import BaseModel, ConfigDict, Field, SecretStr


# Nhận vé đổi mật khẩu và mật khẩu mới, che cả hai trong biểu diễn dữ liệu.
class FirstPassword(BaseModel):
    model_config = ConfigDict(extra="forbid")
    changeTicket: SecretStr = Field(max_length=2048)
    newPassword: SecretStr = Field(min_length=12, max_length=1024)
