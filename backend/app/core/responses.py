"""Meta Lift's shared JSON response envelope."""

from collections.abc import Mapping, Sequence
from typing import Any, TypedDict

from fastapi.encoders import jsonable_encoder
from fastapi.responses import JSONResponse
from pydantic import BaseModel, ConfigDict

from app.core.constants import SUCCESS, SYSTEM_ERROR
from app.core.trace import resolve_trace_id


class ErrorDetail(BaseModel):
    """Safe validation or application error returned in the envelope."""

    model_config = ConfigDict(extra="forbid")

    field: str | None = None
    code: str
    message: str
    rejected_value: Any = None


class ApiResponse(TypedDict):
    """The public JSON envelope shared by Meta Lift API responses."""

    success: bool
    businessCode: str
    message: str
    data: Any
    meta: dict[str, Any]
    traceId: str
    errors: list[dict[str, Any]]


def _serialize_error(error: ErrorDetail) -> dict[str, Any]:
    result: dict[str, Any] = {
        "field": error.field,
        "code": error.code,
        "message": error.message,
    }
    if error.rejected_value is not None:
        result["rejectedValue"] = jsonable_encoder(error.rejected_value)
    return result


def success_response(
    *,
    business_code: str = SUCCESS,
    message: str = "Yêu cầu đã được xử lý thành công.",
    trace_id: str | None = None,
    data: Any = None,
    meta: Mapping[str, Any] | None = None,
) -> ApiResponse:
    """Build a success envelope without creating an HTTP response."""
    return {
        "success": True,
        "businessCode": business_code,
        "message": message,
        "data": jsonable_encoder(data),
        "meta": dict(meta or {}),
        "traceId": resolve_trace_id(trace_id),
        "errors": [],
    }


def error_response(
    *,
    status_code: int = 500,
    business_code: str = SYSTEM_ERROR,
    message: str = "Hệ thống chưa thể xử lý yêu cầu.",
    trace_id: str | None = None,
    errors: Sequence[ErrorDetail] = (),
    headers: Mapping[str, str] | None = None,
) -> JSONResponse:
    """Build a safe error response using the shared Meta Lift envelope."""
    resolved_trace_id = resolve_trace_id(trace_id)
    response_headers = dict(headers or {})
    response_headers["X-Trace-Id"] = resolved_trace_id
    content: ApiResponse = {
        "success": False,
        "businessCode": business_code,
        "message": message,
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
