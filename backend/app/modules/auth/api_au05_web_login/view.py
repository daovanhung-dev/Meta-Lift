"""Điều phối API phiên trình duyệt."""

from typing import Annotated

from fastapi import Depends, Request, Response
from fastapi.responses import JSONResponse
from sqlalchemy.orm import Session

from app.core.config import Settings
from app.core.database import get_db
from app.core.responses import ApiResponse, success_response
from app.modules.auth.api_au01_login.models import LoginRequest
from app.modules.auth.api_au01_login.view import login
from app.modules.auth.web_session import (
    WebLoginRequest,
    _is_same_origin,
    _origin_error,
    _set_session_cookies,
)


# Đăng nhập trình duyệt và chỉ trả access token cho JavaScript trong RAM.
def web_login(
    payload: WebLoginRequest,
    request: Request,
    response: Response,
    db: Annotated[Session, Depends(get_db)],
) -> ApiResponse | JSONResponse:
    settings: Settings = request.app.state.settings
    response.headers["Cache-Control"] = "no-store"
    if not _is_same_origin(request):
        return _origin_error(settings)
    result = login(
        LoginRequest(identifier=payload.identifier, password=payload.password),
        db,
        settings,
        request.headers.get("x-real-ip", request.client.host if request.client else "unknown"),
    )
    if isinstance(result, JSONResponse):
        result.headers["Cache-Control"] = "no-store"
        return result
    data = dict(result["data"])
    if data.get("mustChangePassword") is True:
        return result
    refresh_token = data.pop("refreshToken")
    _set_session_cookies(
        response,
        settings=settings,
        refresh_token=refresh_token,
        remember_login=payload.rememberLogin,
    )
    return success_response(
        data=data,
        message="Đăng nhập thành công.",
        settings=settings,
    )
