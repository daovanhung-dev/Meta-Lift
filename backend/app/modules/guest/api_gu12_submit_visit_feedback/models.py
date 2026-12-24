"""Request model cho API Guest gửi feedback SiteVisit."""

from pydantic import BaseModel, ConfigDict, Field, field_validator


# Kiểm tra rating và chuẩn hóa comment trước khi lưu feedback bất biến.
class SubmitVisitFeedbackRequest(BaseModel):
    model_config = ConfigDict(extra="forbid", populate_by_name=True)

    rating: int = Field(ge=1, le=5)
    comment: str | None = Field(default=None, max_length=2000)

    # Chuyển comment rỗng thành null và giới hạn theo chuỗi sau khi trim.
    @field_validator("comment")
    @classmethod
    def normalize_comment(cls, value: str | None) -> str | None:
        if value is None:
            return None
        cleaned = value.strip()
        if len(cleaned) > 2000:
            raise ValueError("comment không được vượt quá 2.000 ký tự.")
        return cleaned or None
