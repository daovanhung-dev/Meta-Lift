"""Model request và response cho API Admin."""

from uuid import UUID

from pydantic import BaseModel, ConfigDict, Field


# Kiểm tra technician và lý do khi thay người phụ trách dự án.
class AssignmentCommand(BaseModel):
    model_config = ConfigDict(extra="forbid")

    technicianId: UUID
    templateId: UUID | None = None
    reason: str | None = Field(default=None, max_length=4000)
