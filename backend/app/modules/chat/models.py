"""Dữ liệu tin nhắn dùng chung cho người dùng và khách mời."""

from uuid import UUID

from pydantic import BaseModel, ConfigDict, Field


# Giới hạn nội dung và dùng mã gửi ổn định khi thử lại.
class Message(BaseModel):
    model_config = ConfigDict(extra="forbid", str_strip_whitespace=True)
    clientId: UUID
    recipientId: UUID | None = None
    text: str = Field(min_length=1, max_length=4000)
