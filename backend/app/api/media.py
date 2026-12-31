"""Đăng ký các API media dùng chung."""

from fastapi import APIRouter

from app.core.responses import ApiResponse
from app.modules.sale.api_me01_download_media.view import download_media
from app.modules.sale.api_me02_upload_workflow_evidence.view import upload_workflow_evidence
from app.modules.sale.api_sl15_get_media_access.view import get_media_access

media_router = APIRouter(prefix="/media", tags=["media"])

media_router.add_api_route(
    "/sites/{siteId}/workflow-evidence",
    upload_workflow_evidence,
    methods=["POST"],
    response_model=ApiResponse,
    status_code=201,
)
media_router.add_api_route(
    "/{mediaRef}/access",
    get_media_access,
    methods=["GET"],
    response_model=ApiResponse,
    status_code=200,
)
media_router.add_api_route(
    "/{mediaRef}/download",
    download_media,
    methods=["GET"],
    response_model=None,
    status_code=200,
)
