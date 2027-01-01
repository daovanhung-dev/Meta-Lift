"""Mô hình dữ liệu đầu vào cho API cập nhật phiên chat AI."""

from pydantic import BaseModel, ConfigDict, Field, model_validator


# Nhận tiêu đề mới và/hoặc trạng thái ghim cho phiên chat AI của Admin.
class UpdateAiChatSessionRequest(BaseModel):
    model_config = ConfigDict(extra="forbid", populate_by_name=True, str_strip_whitespace=True)

    title: str | None = Field(default=None, min_length=1, max_length=200)
    is_pinned: bool | None = Field(default=None, alias="isPinned")

    # Bắt buộc cung cấp ít nhất một trường cần cập nhật.
    @model_validator(mode="after")
    def require_any_field(self) -> "UpdateAiChatSessionRequest":
        if self.title is None and self.is_pinned is None:
            raise ValueError("Cần cung cấp tiêu đề hoặc trạng thái ghim.")
        return self
