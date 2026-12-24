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
from app.core.database import build_engine, build_session_factory
from app.core.middleware import TraceIdMiddleware
from app.core.responses import ErrorDetail, error_response
from app.core.security.authorization import (
    AuthenticationError,
    authentication_error_handler,
)
from app.core.trace import get_trace_id

logger = logging.getLogger("metalift.api")


# Chuẩn hóa vị trí lỗi request thành tên trường có thể hiển thị.
def _field_name(location: tuple[Any, ...]) -> str | None:
    parts = [str(part) for part in location if part not in {"body", "query", "path", "header"}]
    return ".".join(parts) if parts else None


# Chuyển lỗi xác thực request thành response chuẩn theo Settings của app.
def _validation_response(
    exc: RequestValidationError,
    settings: Settings,
) -> JSONResponse:
    issues = exc.errors()
    if any(issue.get("type") == "json_invalid" for issue in issues):
        return error_response(
            status_code=400,
            business_code=settings.constants.malformed_request,
            message="Request không đúng định dạng.",
            trace_id=get_trace_id(),
            errors=[
                ErrorDetail(
                    field=None,
                    code=settings.constants.malformed_request,
                    message="JSON body không phân tích được.",
                )
            ],
            settings=settings,
        )

    error_details: list[ErrorDetail] = []
    codes: set[str] = set()
    for issue in issues:
        code = (
            settings.constants.required_field_missing
            if issue.get("type") == "missing"
            else settings.constants.invalid_field
        )
        codes.add(code)
        error_details.append(
            ErrorDetail(
                field=_field_name(tuple(issue.get("loc", ()))),
                code=code,
                message=(
                    "Thiếu trường bắt buộc."
                    if code == settings.constants.required_field_missing
                    else "Giá trị trường không hợp lệ."
                ),
            )
        )

    business_code = next(iter(codes)) if len(codes) == 1 else settings.constants.invalid_field
    message = (
        "Thiếu một hoặc nhiều trường bắt buộc."
        if business_code == settings.constants.required_field_missing
        else "Một hoặc nhiều trường không hợp lệ."
    )
    return error_response(
        status_code=422,
        business_code=business_code,
        message=message,
        trace_id=get_trace_id(),
        errors=error_details,
        settings=settings,
    )


# Chuẩn hóa HTTP exception và giữ lại các header phản hồi cần thiết.
async def _http_exception_handler(
    request: Request,
    exc: Exception,
) -> JSONResponse:
    settings: Settings = request.app.state.settings
    if not isinstance(exc, StarletteHTTPException):
        return error_response(trace_id=get_trace_id(), settings=settings)
    details = next(
        (
            (business_code, message)
            for status_code, business_code, message in settings.constants.http_error_details
            if status_code == exc.status_code
        ),
        None,
    )
    if details is None:
        return error_response(trace_id=get_trace_id(), settings=settings)
    business_code, message = details
    return error_response(
        status_code=exc.status_code,
        business_code=business_code,
        message=message,
        trace_id=get_trace_id(),
        errors=[ErrorDetail(field=None, code=business_code, message=message)],
        headers=exc.headers,
        settings=settings,
    )


# Bắt lỗi validation từ FastAPI và chuyển tiếp Settings của ứng dụng.
async def _validation_exception_handler(
    request: Request,
    exc: Exception,
) -> JSONResponse:
    settings: Settings = request.app.state.settings
    if not isinstance(exc, RequestValidationError):
        return error_response(trace_id=get_trace_id(), settings=settings)
    return _validation_response(exc, settings)


# Ghi log lỗi nội bộ kèm trace ID nhưng chỉ trả thông báo an toàn cho client.
async def _unhandled_exception_handler(request: Request, exc: Exception) -> JSONResponse:
    settings: Settings = request.app.state.settings
    trace_id = get_trace_id()
    logger.error(
        "Unhandled API exception (%s)",
        type(exc).__name__,
        extra={"trace_id": trace_id},
    )
    return error_response(trace_id=trace_id, settings=settings)


# Lắp ráp ứng dụng FastAPI, router, middleware và vòng đời database.
def create_app(settings: Settings | None = None) -> FastAPI:
    """Create the FastAPI app and own shared database resources in its lifespan."""
    config = settings or get_settings()

    # Tạo và giải phóng tài nguyên database theo vòng đời ứng dụng.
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
                config.constants.trace_id_header.decode("ascii"),
            ],
        )
    app.add_middleware(TraceIdMiddleware, settings=config)

    app.add_exception_handler(StarletteHTTPException, _http_exception_handler)
    app.add_exception_handler(RequestValidationError, _validation_exception_handler)
    app.add_exception_handler(AuthenticationError, authentication_error_handler)
    app.add_exception_handler(Exception, _unhandled_exception_handler)
    app.include_router(health_router)
    app.include_router(api_v1_router)
    return app


app = create_app()
