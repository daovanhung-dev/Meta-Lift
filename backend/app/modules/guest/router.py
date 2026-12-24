"""Router đăng ký các API Customer theo thứ tự trong Guest contract."""

from fastapi import APIRouter

from app.core.responses import ApiResponse
from app.modules.guest.api_gu01_start_registration.view import start_registration
from app.modules.guest.api_gu02_verify_registration.view import verify_registration
from app.modules.guest.api_gu03_resend_registration_code.view import resend_registration_code
from app.modules.guest.api_gu04_get_customer_session.view import get_customer_session
from app.modules.guest.api_gu05_list_customer_projects.view import list_customer_projects
from app.modules.guest.api_gu06_get_customer_project.view import get_customer_project
from app.modules.guest.api_gu07_get_customer_project_progress.view import (
    get_customer_project_progress,
)
from app.modules.guest.api_gu08_list_customer_visit_schedules.view import (
    list_customer_visit_schedules,
)
from app.modules.guest.api_gu09_get_project_technician.view import get_project_technician
from app.modules.guest.api_gu10_list_completed_site_visits.view import (
    list_completed_site_visits,
)
from app.modules.guest.api_gu11_get_completed_site_visit.view import get_completed_site_visit
from app.modules.guest.api_gu12_submit_visit_feedback.view import submit_visit_feedback
from app.modules.guest.api_gu13_list_customer_notifications.view import (
    list_customer_notifications,
)
from app.modules.guest.api_gu14_mark_customer_notification_read.view import (
    mark_customer_notification_read,
)

router = APIRouter(prefix="/guest")

router.add_api_route(
    "/registrations",
    start_registration,
    methods=["POST"],
    response_model=ApiResponse,
    status_code=202,
    tags=["guest"],
)
router.add_api_route(
    "/registrations/{registrationId}/verification",
    verify_registration,
    methods=["POST"],
    response_model=ApiResponse,
    status_code=200,
    responses={201: {"model": ApiResponse}},
    tags=["guest"],
)
router.add_api_route(
    "/registrations/{registrationId}/resend-code",
    resend_registration_code,
    methods=["POST"],
    response_model=ApiResponse,
    status_code=202,
    tags=["guest"],
)
router.add_api_route(
    "/session",
    get_customer_session,
    methods=["GET"],
    response_model=ApiResponse,
    status_code=200,
    tags=["guest"],
)
router.add_api_route(
    "/projects",
    list_customer_projects,
    methods=["GET"],
    response_model=ApiResponse,
    status_code=200,
    tags=["guest"],
)
router.add_api_route(
    "/projects/{projectId}",
    get_customer_project,
    methods=["GET"],
    response_model=ApiResponse,
    status_code=200,
    tags=["guest"],
)
router.add_api_route(
    "/projects/{projectId}/progress",
    get_customer_project_progress,
    methods=["GET"],
    response_model=ApiResponse,
    status_code=200,
    tags=["guest"],
)
router.add_api_route(
    "/projects/{projectId}/visit-schedules",
    list_customer_visit_schedules,
    methods=["GET"],
    response_model=ApiResponse,
    status_code=200,
    tags=["guest"],
)
router.add_api_route(
    "/projects/{projectId}/technician",
    get_project_technician,
    methods=["GET"],
    response_model=ApiResponse,
    status_code=200,
    tags=["guest"],
)
router.add_api_route(
    "/projects/{projectId}/site-visits",
    list_completed_site_visits,
    methods=["GET"],
    response_model=ApiResponse,
    status_code=200,
    tags=["guest"],
)
router.add_api_route(
    "/projects/{projectId}/site-visits/{siteVisitId}",
    get_completed_site_visit,
    methods=["GET"],
    response_model=ApiResponse,
    status_code=200,
    tags=["guest"],
)
router.add_api_route(
    "/projects/{projectId}/site-visits/{siteVisitId}/feedback",
    submit_visit_feedback,
    methods=["POST"],
    response_model=ApiResponse,
    status_code=201,
    tags=["guest"],
)
router.add_api_route(
    "/notifications",
    list_customer_notifications,
    methods=["GET"],
    response_model=ApiResponse,
    status_code=200,
    tags=["guest"],
)
router.add_api_route(
    "/notifications/{notificationId}/read",
    mark_customer_notification_read,
    methods=["POST"],
    response_model=ApiResponse,
    status_code=200,
    tags=["guest"],
)
