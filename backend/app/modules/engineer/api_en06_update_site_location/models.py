"""Request model cập nhật vị trí thực địa của Site."""

from pydantic import BaseModel, ConfigDict, Field, model_validator


# Kiểm tra địa chỉ, tọa độ và lý do của một lần cập nhật định vị.
class SiteLocationUpdate(BaseModel):
    model_config = ConfigDict(extra="forbid", populate_by_name=True)

    address: str = Field(min_length=1, max_length=2000)
    latitude: float | None = Field(default=None, ge=-90, le=90)
    longitude: float | None = Field(default=None, ge=-180, le=180)
    reason: str = Field(min_length=1, max_length=2000)

    # Chuẩn hóa văn bản và yêu cầu tọa độ phải được gửi theo cặp.
    @model_validator(mode="after")
    def normalize_location(self) -> "SiteLocationUpdate":
        self.address = self.address.strip()
        self.reason = self.reason.strip()
        if not self.address or not self.reason:
            raise ValueError("address và reason không được rỗng.")
        if (self.latitude is None) != (self.longitude is None):
            raise ValueError("latitude và longitude phải cùng có hoặc cùng null.")
        return self
