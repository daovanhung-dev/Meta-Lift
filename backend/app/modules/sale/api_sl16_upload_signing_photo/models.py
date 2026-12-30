"""Schema metadata của ảnh minh chứng ký hợp đồng."""

from datetime import UTC, datetime, timedelta

from pydantic import BaseModel, ConfigDict, Field, model_validator

from app.core.config import Settings


# Kiểm tra metadata ảnh ký có thời điểm chụp hợp lệ.
class SigningPhotoMetadata(BaseModel):
    model_config = ConfigDict(extra="forbid", populate_by_name=True)

    captured_at: datetime = Field(alias="capturedAt")

    # Bắt buộc timezone offset và không nhận thời điểm trong tương lai.
    @model_validator(mode="after")
    def validate_captured_at(self) -> "SigningPhotoMetadata":
        if self.captured_at.tzinfo is None or self.captured_at.utcoffset() is None:
            raise ValueError("capturedAt phải có UTC offset.")
        tolerance = timedelta(seconds=Settings.constants.client_clock_skew_tolerance_seconds)
        if self.captured_at > datetime.now(UTC) + tolerance:
            raise ValueError("capturedAt không được ở tương lai.")
        return self
