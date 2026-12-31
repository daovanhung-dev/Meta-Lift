"""Đăng ký các API mẫu lắp đặt."""

from fastapi import APIRouter

from app.core.responses import ApiResponse
from app.modules.admin.api_ad56_list_installation_templates.view import list_installation_templates
from app.modules.admin.api_ad57_create_installation_template.view import (
    create_installation_template,
)
from app.modules.admin.api_ad58_seed_default_installation_templates.view import (
    seed_default_installation_templates,
)
from app.modules.admin.api_ad59_activate_installation_template.view import (
    activate_installation_template,
)
from app.modules.admin.api_ad60_assign_project_installation_template.view import (
    assign_project_installation_template,
)

router = APIRouter(prefix="/admin", tags=["admin"])

router.add_api_route(
    "/installation-templates",
    list_installation_templates,
    methods=["GET"],
    response_model=ApiResponse,
)
router.add_api_route(
    "/installation-templates",
    create_installation_template,
    methods=["POST"],
    response_model=ApiResponse,
    status_code=201,
)
router.add_api_route(
    "/installation-templates/seed-defaults",
    seed_default_installation_templates,
    methods=["POST"],
    response_model=ApiResponse,
)
router.add_api_route(
    "/installation-templates/{templateId}/activate",
    activate_installation_template,
    methods=["POST"],
    response_model=ApiResponse,
)
router.add_api_route(
    "/projects/{projectId}/installation-template",
    assign_project_installation_template,
    methods=["POST"],
    response_model=ApiResponse,
)
