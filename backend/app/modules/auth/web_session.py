"""Quản lý phiên đăng nhập trình duyệt bằng cookie HttpOnly."""

from typing import Annotated
from urllib.parse import urlsplit

from fastapi import APIRouter, Depends, Request, Response
from fastapi.responses import JSONResponse
from pydantic import BaseModel, ConfigDict, Field, SecretStr
from sqlalchemy.orm import Session

from app.core.config import Settings
from app.core.database import execute_query, get_db, query_one
from app.core.responses import ApiResponse, error_response, success_response
from app.core.security.refresh_token import hash_refresh_token
from app.modules.auth.api_au01_login.models import LoginRequest
from app.modules.auth.api_au01_login.view import login
from app.modules.auth.api_au02_refresh import query as refresh_query
from app.modules.auth.api_au02_refresh.models import RefreshRequest
from app.modules.auth.api_au02_refresh.view import refresh_tokens

router = APIRouter(prefix="/auth/web", tags=["auth"])


# Nhận thông tin đăng nhập và lựa chọn thời hạn cookie của trình duyệt.
class WebLoginRequest(BaseModel):
    model_config = ConfigDict(extra="forbid")

    identifier: str = Field(min_length=1, max_length=128)
    password: SecretStr = Field(min_length=1, max_length=1024)
    rememberLogin: bool = False


# So khớp Origin với host public để chặn yêu cầu cookie từ website khác.
def _is_same_origin(request: Request) -> bool:
    origin = request.headers.get("origin")
    host = request.headers.get("host")
    if not origin or not host:
        return False
    forwarded_proto = request.headers.get("x-forwarded-proto", request.url.scheme)
    scheme = forwarded_proto.split(",", 1)[0].strip().lower()
    try:
        parsed = urlsplit(origin)
        return (
            parsed.scheme.lower() == scheme
            and parsed.netloc.lower() == host.lower()
            and parsed.path == ""
            and parsed.query == ""
            and parsed.fragment == ""
            and parsed.username is None
        )
    except ValueError:
        return False


# Tạo lỗi CSRF theo envelope chung và không cache phản hồi xác thực.
def _origin_error(settings: Settings) -> JSONResponse:
    response = error_response(
        status_code=403,
        business_code=settings.constants.permission_denied,
        message="Nguồn gửi yêu cầu không hợp lệ.",
        settings=settings,
    )
    response.headers["Cache-Control"] = "no-store"
    return response


# Gắn cặp cookie HttpOnly theo đúng lựa chọn ghi nhớ phiên của người dùng.
def _set_session_cookies(
    response: Response,
    *,
    settings: Settings,
    refresh_token: str,
    remember_login: bool,
) -> None:
    max_age = settings.refresh_token_expire_days * 24 * 60 * 60 if remember_login else None
    response.set_cookie(
        key=settings.constants.web_refresh_cookie_name,
        value=refresh_token,
        max_age=max_age,
        secure=True,
        httponly=True,
        samesite="strict",
        path=settings.constants.web_auth_cookie_path,
    )
    response.set_cookie(
        key=settings.constants.web_remember_cookie_name,
        value="1" if remember_login else "0",
        max_age=max_age,
        secure=True,
        httponly=True,
        samesite="strict",
        path=settings.constants.web_auth_cookie_path,
    )


# Xóa cookie phiên trình duyệt bằng lại cùng path và thuộc tính bảo mật.
def _clear_session_cookies(response: Response, *, settings: Settings) -> None:
    for cookie_name in (
        settings.constants.web_refresh_cookie_name,
        settings.constants.web_remember_cookie_name,
    ):
        response.delete_cookie(
            key=cookie_name,
            secure=True,
            httponly=True,
            samesite="strict",
            path=settings.constants.web_auth_cookie_path,
        )


# Đăng nhập trình duyệt và chỉ trả access token cho JavaScript trong RAM.
@router.post("/login", response_model=ApiResponse)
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


# Xoay refresh token từ cookie và đồng bộ thời hạn cookie với lựa chọn nhớ phiên.
@router.post("/refresh", response_model=ApiResponse)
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


# Thu hồi phiên hiện tại trong PostgreSQL và xóa cookie trình duyệt.
@router.post("/logout", response_model=ApiResponse)
def web_logout(
    request: Request,
    response: Response,
    db: Annotated[Session, Depends(get_db)],
) -> ApiResponse | JSONResponse:
    settings: Settings = request.app.state.settings
    response.headers["Cache-Control"] = "no-store"
    if not _is_same_origin(request):
        return _origin_error(settings)
    refresh_token = request.cookies.get(settings.constants.web_refresh_cookie_name)
    if refresh_token:
        record = query_one(
            db,
            refresh_query.FIND_REFRESH_TOKEN_FOR_LOGOUT,
            {"token_hash": hash_refresh_token(refresh_token, settings=settings)},
        )
        if record is not None:
            execute_query(
                db,
                refresh_query.REVOKE_SESSION,
                {"session_id": record["session_id"]},
            )
            db.commit()
        else:
            db.rollback()
    _clear_session_cookies(response, settings=settings)
    return success_response(data={"loggedOut": True}, settings=settings)
