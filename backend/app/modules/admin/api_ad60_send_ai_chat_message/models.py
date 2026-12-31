"""Mô hình dữ liệu đầu vào cho API gửi tin nhắn chat AI của Admin."""

from uuid import UUID

from pydantic import BaseModel, ConfigDict, Field


# Nhận câu hỏi tiếng Việt của Admin và tùy chọn gửi ngay thông báo cho Admin toàn cục.
class SendAiChatMessageRequest(BaseModel):
    model_config = ConfigDict(extra="forbid", populate_by_name=True, str_strip_whitespace=True)

    session_id: UUID | None = Field(default=None, alias="sessionId")
    message: str = Field(min_length=1, max_length=2000)
    notify_admins: bool = Field(default=False, alias="notifyAdmins")
