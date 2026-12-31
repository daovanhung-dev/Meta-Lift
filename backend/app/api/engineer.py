"""Đăng ký các API nghiệp vụ kỹ thuật."""

from fastapi import APIRouter

from app.core.responses import ApiResponse
from app.modules.engineer.api_en08_create_visit_schedule.view import create_visit_schedule
from app.modules.engineer.api_en10_create_schedule_change_request.view import (
    create_schedule_change_request,
)
from app.modules.engineer.api_en11_create_site_visit.view import create_site_visit
from app.modules.engineer.api_en13_create_location_check.view import create_location_check
from app.modules.engineer.api_en14_upsert_site_condition.view import upsert_site_condition
from app.modules.engineer.api_en15_create_construction_report.view import create_construction_report
from app.modules.engineer.api_en16_create_technical_contact.view import create_technical_contact
from app.modules.engineer.api_en18_create_installation_agreement.view import (
    create_installation_agreement,
)
from app.modules.engineer.api_en19_create_installation_progress_update.view import (
    create_installation_progress_update,
)
from app.modules.engineer.api_en20_complete_installation_checklist_item.view import (
    complete_installation_checklist_item,
)
from app.modules.engineer.api_en21_complete_installation_milestone.view import (
    complete_installation_milestone,
)
from app.modules.engineer.api_en22_complete_installation_plan.view import complete_installation_plan

router = APIRouter(prefix="/engineer", tags=["engineer"])

router.add_api_route(
    "/projects/{projectId}/visit-schedules",
    create_visit_schedule,
    methods=["POST"],
    response_model=ApiResponse,
    status_code=201,
)
router.add_api_route(
    "/visit-schedules/{scheduleId}/change-requests",
    create_schedule_change_request,
    methods=["POST"],
    response_model=ApiResponse,
    status_code=201,
)
router.add_api_route(
    "/visit-schedules/{scheduleId}/site-visits",
    create_site_visit,
    methods=["POST"],
    response_model=ApiResponse,
    status_code=201,
)
router.add_api_route(
    "/site-visits/{siteVisitId}/location-checks",
    create_location_check,
    methods=["POST"],
    response_model=ApiResponse,
    status_code=201,
)
router.add_api_route(
    "/site-visits/{siteVisitId}/condition",
    upsert_site_condition,
    methods=["PUT"],
    response_model=ApiResponse,
    responses={201: {"model": ApiResponse}},
)
router.add_api_route(
    "/site-visits/{siteVisitId}/construction-report",
    create_construction_report,
    methods=["POST"],
    response_model=ApiResponse,
)
router.add_api_route(
    "/projects/{projectId}/technical-contacts",
    create_technical_contact,
    methods=["POST"],
    response_model=ApiResponse,
    status_code=201,
)
router.add_api_route(
    "/projects/{projectId}/installation-plan/agreement",
    create_installation_agreement,
    methods=["PUT"],
    response_model=ApiResponse,
    responses={201: {"model": ApiResponse}},
)
router.add_api_route(
    "/installation-plans/{installationPlanId}/progress-updates",
    create_installation_progress_update,
    methods=["POST"],
    response_model=ApiResponse,
    status_code=201,
)
router.add_api_route(
    "/installation-milestones/{milestoneId}/checklist-items/{itemId}/completion",
    complete_installation_checklist_item,
    methods=["POST"],
    response_model=ApiResponse,
)
router.add_api_route(
    "/installation-milestones/{milestoneId}/completion",
    complete_installation_milestone,
    methods=["POST"],
    response_model=ApiResponse,
)
router.add_api_route(
    "/installation-plans/{installationPlanId}/completion",
    complete_installation_plan,
    methods=["POST"],
    response_model=ApiResponse,
)
