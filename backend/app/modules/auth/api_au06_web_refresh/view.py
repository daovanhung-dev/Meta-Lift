"""Điều phối API phiên trình duyệt."""

from typing import Annotated

from fastapi import Depends, Request, Response
from fastapi.responses import JSONResponse
from sqlalchemy.orm import Session

from app.core.config import Settings
from app.core.database import get_db
from app.core.responses import ApiResponse, error_response, success_response
from app.modules.auth.api_au02_refresh.models import RefreshRequest
from app.modules.auth.api_au02_refresh.view import refresh_tokens
from app.modules.auth.web_session import (
    _clear_session_cookies,
    _is_same_origin,
    _origin_error,
    _set_session_cookies,
)


# Xoay refresh token từ cookie và đồng bộ thời hạn cookie với lựa chọn nhớ phiên.
def web_refresh(
    request: Request,
    response: Response,
    db: Annotated[Session, Depends(get_db)],
) -> ApiResponse | JSONResponse:
    settings: Settings = request.app.state.settings
    response.headers["Cache-Control"] = "no-store"
    if not _is_same_origin(request):
        return _origin_error(settings)
    cookie_name = settings.constants.web_refresh_cookie_name
    refresh_token = request.cookies.get(cookie_name)
    if not refresh_token:
        result = error_response(status_code=401, settings=settings)
        result.headers["Cache-Control"] = "no-store"
        _clear_session_cookies(result, settings=settings)
        return result
    refreshed = refresh_tokens(RefreshRequest(refreshToken=refresh_token), db, settings)
    if isinstance(refreshed, JSONResponse):
        refreshed.headers["Cache-Control"] = "no-store"
        if refreshed.status_code == 401:
            _clear_session_cookies(refreshed, settings=settings)
        return refreshed
    data = dict(refreshed["data"])
    rotated_refresh_token = data.pop("refreshToken")
    remember_login = request.cookies.get(settings.constants.web_remember_cookie_name) == "1"
    _set_session_cookies(
        response,
        settings=settings,
        refresh_token=rotated_refresh_token,
        remember_login=remember_login,
    )
    return success_response(
        data=data,
        message="Phiên đăng nhập đã được làm mới.",
        settings=settings,
    )
