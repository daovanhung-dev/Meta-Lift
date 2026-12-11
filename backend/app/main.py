"""Application composition root."""

import logging
from collections.abc import AsyncIterator
from contextlib import asynccontextmanager
from typing import Any

from fastapi import FastAPI, Request
from fastapi.exceptions import RequestValidationError
from fastapi.middleware.cors import CORSMiddleware
from fastapi.responses import JSONResponse
from starlette.exceptions import HTTPException as StarletteHTTPException

from app.api.health import router as health_router
from app.api.v1 import router as api_v1_router
from app.core.config import Settings, get_settings
from app.core.constants import (
    INVALID_CREDENTIALS,
    INVALID_FIELD,
    MALFORMED_REQUEST,
    METHOD_NOT_ALLOWED,
    NOT_ACCEPTABLE,
    PERMISSION_DENIED,
    REQUIRED_FIELD_MISSING,
    RESOURCE_NOT_FOUND,
    SYSTEM_UNAVAILABLE,
)
from app.core.database import build_engine, build_session_factory
from app.core.middleware import TraceIdMiddleware
from app.core.responses import ErrorDetail, error_response
from app.core.trace import get_trace_id

logger = logging.getLogger("metalift.api")

_HTTP_ERROR_DETAILS: dict[int, tuple[str, str]] = {
    400: (MALFORMED_REQUEST, "Request không đúng định dạng."),
    401: (INVALID_CREDENTIALS, "Thông tin xác thực không hợp lệ."),
    403: (PERMISSION_DENIED, "Bạn không có quyền thực hiện thao tác này."),
    404: (RESOURCE_NOT_FOUND, "Không tìm thấy tài nguyên."),
    405: (METHOD_NOT_ALLOWED, "HTTP method không được hỗ trợ."),
    406: (NOT_ACCEPTABLE, "Định dạng response không được hỗ trợ."),
    503: (SYSTEM_UNAVAILABLE, "Hệ thống tạm thời chưa sẵn sàng."),
}


def _field_name(location: tuple[Any, ...]) -> str | None:
    parts = [str(part) for part in location if part not in {"body", "query", "path", "header"}]
    return ".".join(parts) if parts else None


def _validation_response(exc: RequestValidationError) -> JSONResponse:
    issues = exc.errors()
    if any(issue.get("type") == "json_invalid" for issue in issues):
        return error_response(
            status_code=400,
            business_code=MALFORMED_REQUEST,
            message="Request không đúng định dạng.",
            trace_id=get_trace_id(),
            errors=[
                ErrorDetail(
                    field=None,
                    code=MALFORMED_REQUEST,
                    message="JSON body không phân tích được.",
                )
            ],
        )

    error_details: list[ErrorDetail] = []
    codes: set[str] = set()
    for issue in issues:
        code = REQUIRED_FIELD_MISSING if issue.get("type") == "missing" else INVALID_FIELD
        codes.add(code)
        error_details.append(
            ErrorDetail(
                field=_field_name(tuple(issue.get("loc", ()))),
                code=code,
                message=(
                    "Thiếu trường bắt buộc."
                    if code == REQUIRED_FIELD_MISSING
                    else "Giá trị trường không hợp lệ."
                ),
            )
        )

    business_code = next(iter(codes)) if len(codes) == 1 else INVALID_FIELD
    message = (
        "Thiếu một hoặc nhiều trường bắt buộc."
        if business_code == REQUIRED_FIELD_MISSING
        else "Một hoặc nhiều trường không hợp lệ."
    )
    return error_response(
        status_code=422,
        business_code=business_code,
        message=message,
        trace_id=get_trace_id(),
        errors=error_details,
    )


async def _http_exception_handler(
    request: Request,
    exc: Exception,
) -> JSONResponse:
    del request
    if not isinstance(exc, StarletteHTTPException):
        return error_response(trace_id=get_trace_id())
    details = _HTTP_ERROR_DETAILS.get(exc.status_code)
    if details is None:
        return error_response(trace_id=get_trace_id())
    business_code, message = details
    return error_response(
        status_code=exc.status_code,
        business_code=business_code,
        message=message,
        trace_id=get_trace_id(),
        errors=[ErrorDetail(field=None, code=business_code, message=message)],
        headers=exc.headers,
    )


async def _validation_exception_handler(
    request: Request,
    exc: Exception,
) -> JSONResponse:
    del request
    if not isinstance(exc, RequestValidationError):
        return error_response(trace_id=get_trace_id())
    return _validation_response(exc)


async def _unhandled_exception_handler(request: Request, exc: Exception) -> JSONResponse:
    del request
    trace_id = get_trace_id()
    logger.error(
        "Unhandled API exception (%s)",
        type(exc).__name__,
        extra={"trace_id": trace_id},
    )
    return error_response(trace_id=trace_id)


def create_app(settings: Settings | None = None) -> FastAPI:
    """Create the FastAPI app and own shared database resources in its lifespan."""
    config = settings or get_settings()

    @asynccontextmanager
    async def lifespan(app: FastAPI) -> AsyncIterator[None]:
        database_engine = build_engine(config)
        app.state.database_engine = database_engine
        app.state.session_factory = build_session_factory(database_engine)
        try:
            yield
        finally:
            database_engine.dispose()

    app = FastAPI(
        title=config.app_name,
        version="0.1.0",
        lifespan=lifespan,
    )
    app.state.settings = config

    if config.cors_allowed_origins:
        app.add_middleware(
            CORSMiddleware,
            allow_origins=config.cors_allowed_origins,
            allow_credentials=False,
            allow_methods=["GET", "POST", "PUT", "PATCH", "DELETE", "OPTIONS"],
            allow_headers=[
                "Accept",
                "Authorization",
                "Content-Type",
                "Idempotency-Key",
                "X-Trace-Id",
            ],
        )
    app.add_middleware(TraceIdMiddleware)

    app.add_exception_handler(StarletteHTTPException, _http_exception_handler)
    app.add_exception_handler(RequestValidationError, _validation_exception_handler)
    app.add_exception_handler(Exception, _unhandled_exception_handler)
    app.include_router(health_router)
    app.include_router(api_v1_router)
    return app


app = create_app()
