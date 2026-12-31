"""Đăng ký các API thông tin chủ nhà."""

from fastapi import APIRouter

from app.core.responses import ApiResponse
from app.modules.sale.api_on01_save_owner.view import save_owner
from app.modules.sale.api_on02_read_address.view import read_address
from app.modules.sale.api_on03_decide_address.view import decide_address

router = APIRouter(tags=["onboarding"])

router.add_api_route(
    "/sale/projects/{project_id}/owner", save_owner, methods=["POST"], response_model=ApiResponse
)
router.add_api_route(
    "/guest/projects/{project_id}/address",
    read_address,
    methods=["GET"],
    response_model=ApiResponse,
)
router.add_api_route(
    "/guest/projects/{project_id}/address",
    decide_address,
    methods=["POST"],
    response_model=ApiResponse,
)
