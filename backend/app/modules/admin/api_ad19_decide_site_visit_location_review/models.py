"""Model request và response cho API Admin."""

from typing import Literal

from pydantic import BaseModel, ConfigDict, Field


# Kiểm tra quyết định duyệt ngoại lệ GPS.
class LocationDecisionRequest(BaseModel):
    model_config = ConfigDict(extra="forbid")

    decision: Literal["APPROVE", "REJECT", "OVERRIDE"]
    reason: str | None = Field(default=None, max_length=4000)
