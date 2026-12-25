from pydantic import BaseModel, ConfigDict, Field


# Định nghĩa một lô hồ sơ thô để từng dòng có thể được kiểm tra độc lập.
class BulkLeadImportRequest(BaseModel):
    model_config = ConfigDict(extra="forbid")

    rows: list[dict[str, object]] = Field(min_length=1, max_length=500)
