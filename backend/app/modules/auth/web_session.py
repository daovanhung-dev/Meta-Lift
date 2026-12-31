"""Quản lý phiên đăng nhập trình duyệt bằng cookie HttpOnly."""

from urllib.parse import urlsplit

from fastapi import Request, Response
from fastapi.responses import JSONResponse
from pydantic import BaseModel, ConfigDict, Field, SecretStr

from app.core.config import Settings
from app.core.responses import error_response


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
