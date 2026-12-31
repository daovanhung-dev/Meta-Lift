"""Meta Lift's shared JSON response envelope."""

from collections.abc import Mapping, Sequence
from typing import Any, TypedDict

from fastapi.encoders import jsonable_encoder
from fastapi.responses import JSONResponse
from pydantic import BaseModel, ConfigDict

from app.core.config import Settings, get_settings
from app.core.trace import resolve_trace_id


# Mô tả một lỗi an toàn có thể trả về cho client.
class ErrorDetail(BaseModel):
    """Safe validation or application error returned in the envelope."""

    model_config = ConfigDict(extra="forbid")

    field: str | None = None
    code: str
    message: str
    rejected_value: Any = None


# Khai báo các trường chuẩn của response JSON dùng chung.
class ApiResponse(TypedDict):
    """The public JSON envelope shared by Meta Lift API responses."""

    success: bool
    businessCode: str
    message: str
    data: Any
    meta: dict[str, Any]
    traceId: str
    errors: list[dict[str, Any]]


# Chuyển chi tiết lỗi sang cấu trúc JSON và chỉ thêm giá trị bị từ chối khi có.
def _serialize_error(error: ErrorDetail) -> dict[str, Any]:
    result: dict[str, Any] = {
        "field": error.field,
        "code": error.code,
        "message": error.message,
    }
    if error.rejected_value is not None:
        result["rejectedValue"] = jsonable_encoder(error.rejected_value)
    return result


# Tạo payload thành công theo cấu trúc response chuẩn của ứng dụng.
def success_response(
    *,
    business_code: str | None = None,
    message: str = "Yêu cầu đã được xử lý thành công.",
    trace_id: str | None = None,
    data: Any = None,
    meta: Mapping[str, Any] | None = None,
    settings: Settings | None = None,
) -> ApiResponse:
    """Build a success envelope without creating an HTTP response."""
    config = settings or get_settings()
    return {
        "success": True,
        "businessCode": (config.constants.success if business_code is None else business_code),
        "message": message,
        "data": jsonable_encoder(data),
        "meta": dict(meta or {}),
        "traceId": resolve_trace_id(trace_id),
        "errors": [],
    }


# Tạo JSONResponse lỗi an toàn với business code mặc định từ Settings.
def error_response(
    *,
    status_code: int = 500,
    business_code: str | None = None,
    message: str = "Hệ thống chưa thể xử lý yêu cầu.",
    trace_id: str | None = None,
    errors: Sequence[ErrorDetail] = (),
    headers: Mapping[str, str] | None = None,
    settings: Settings | None = None,
) -> JSONResponse:
    """Build a safe error response using the shared Meta Lift envelope."""
    config = settings or get_settings()
    resolved_business_code = (
        config.constants.resource_not_found
        if business_code is None and status_code == 404
        else (config.constants.system_error if business_code is None else business_code)
    )
    resolved_message = (
        "Không tìm thấy dữ liệu yêu cầu."
        if business_code is None
        and status_code == 404
        and message == "Hệ thống chưa thể xử lý yêu cầu."
        else message
    )
    resolved_trace_id = resolve_trace_id(trace_id)
    response_headers = dict(headers or {})
    response_headers[config.constants.trace_id_header.decode("ascii")] = resolved_trace_id
    content: ApiResponse = {
        "success": False,
        "businessCode": resolved_business_code,
        "message": resolved_message,
        "data": None,
        "meta": {},
        "traceId": resolved_trace_id,
        "errors": [_serialize_error(error) for error in errors],
    }
    return JSONResponse(
        status_code=status_code,
        headers=response_headers,
        content=jsonable_encoder(content),
    )
