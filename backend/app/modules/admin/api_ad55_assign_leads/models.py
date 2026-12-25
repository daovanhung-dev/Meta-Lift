from uuid import UUID

from pydantic import BaseModel, ConfigDict, Field, field_validator


# Định nghĩa một lô Lead chưa phân công và Sale nhận phụ trách.
class AssignLeadsRequest(BaseModel):
    model_config = ConfigDict(extra="forbid", populate_by_name=True)

    lead_ids: list[UUID] = Field(alias="leadIds", min_length=1, max_length=500)
    sale_id: UUID = Field(alias="saleId")

    # Từ chối danh sách lặp để mỗi Lead chỉ được xử lý một lần.
    @field_validator("lead_ids")
    @classmethod
    def unique_leads(cls, value: list[UUID]) -> list[UUID]:
        if len(value) != len(set(value)):
            raise ValueError("Danh sách Lead không được chứa ID trùng.")
        return value
