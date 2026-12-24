"""Model request và response cho API Admin."""

from pydantic import BaseModel, ConfigDict, Field, model_validator


# Kiểm tra chỉ thị Admin có nội dung hiển thị được.
class AdminInstructionCommand(BaseModel):
    model_config = ConfigDict(extra="forbid")

    content: str = Field(max_length=20000)

    # Chuẩn hóa khoảng trắng và từ chối nội dung rỗng.
    @model_validator(mode="after")
    def normalize_content(self) -> "AdminInstructionCommand":
        self.content = self.content.strip()
        return self
