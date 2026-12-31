from typing import Literal

from pydantic import BaseModel, ConfigDict, Field


# Giới hạn token ở định dạng Android do FCM cấp.
class PushDeviceRequest(BaseModel):
    model_config = ConfigDict(extra="forbid", str_strip_whitespace=True)

    token: str = Field(min_length=40, max_length=4096)
    platform: Literal["ANDROID"]
