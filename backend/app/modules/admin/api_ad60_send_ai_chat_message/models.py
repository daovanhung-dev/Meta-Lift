"""Mô hình dữ liệu đầu vào cho API gửi tin nhắn chat AI của Admin."""

from uuid import UUID

from pydantic import BaseModel, ConfigDict, Field


# Nhận câu hỏi tiếng Việt của Admin, phạm vi lọc và ngữ cảnh bổ sung nếu có.
class SendAiChatMessageRequest(BaseModel):
    model_config = ConfigDict(extra="forbid", populate_by_name=True, str_strip_whitespace=True)

    session_id: UUID | None = Field(default=None, alias="sessionId")
    message: str = Field(min_length=1, max_length=2000)
    scope: str = Field(default="all", max_length=32)
    context_note: str | None = Field(default=None, alias="contextNote", max_length=600)
    notify_admins: bool = Field(default=False, alias="notifyAdmins")
