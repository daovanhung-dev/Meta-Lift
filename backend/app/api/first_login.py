"""Đăng ký các API đổi mật khẩu đầu tiên."""

from fastapi import APIRouter

from app.core.responses import ApiResponse
from app.modules.auth.api_au04_change_first_password.view import change_first_password

router = APIRouter(prefix="/auth", tags=["auth"])

router.add_api_route(
    "/first-password", change_first_password, methods=["POST"], response_model=ApiResponse
)
