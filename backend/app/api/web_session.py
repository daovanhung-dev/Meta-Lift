"""Đăng ký các API phiên trình duyệt."""

from fastapi import APIRouter

from app.core.responses import ApiResponse
from app.modules.auth.api_au05_web_login.view import web_login
from app.modules.auth.api_au06_web_refresh.view import web_refresh
from app.modules.auth.api_au07_web_logout.view import web_logout

router = APIRouter(prefix="/auth/web", tags=["auth"])

router.add_api_route("/login", web_login, methods=["POST"], response_model=ApiResponse)
router.add_api_route("/refresh", web_refresh, methods=["POST"], response_model=ApiResponse)
router.add_api_route("/logout", web_logout, methods=["POST"], response_model=ApiResponse)
