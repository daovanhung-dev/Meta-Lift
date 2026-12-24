"""Request cho API xác minh OTP đăng ký Customer."""

from pydantic import BaseModel, ConfigDict, Field


# Chỉ nhận OTP sáu chữ số ASCII và không cho trường dư trong JSON.
class VerifyRegistrationRequest(BaseModel):
    model_config = ConfigDict(extra="forbid", populate_by_name=True)

    code: str = Field(pattern=r"^[0-9]{6}$")
