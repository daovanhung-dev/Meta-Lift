"""Router API phiên bản v1."""

from typing import Annotated

from fastapi import APIRouter, Depends, Header, Request, Response
from fastapi.responses import JSONResponse
from sqlalchemy.orm import Session

from app.api.chat import router as chat_router
from app.api.commercial import router as commercial_router
from app.api.engineer import router as engineer_router
from app.api.first_login import router as first_login_router
from app.api.guest import router as guest_router
from app.api.installation_templates import router as installation_templates_router
from app.api.maintenance import router as service_router
from app.api.media import media_router
from app.api.onboarding import router as owner_router
from app.api.push_devices import router as push_devices_router
from app.api.qt_kt_workflow import router as qt_kt_workflow_router
from app.api.sale import router as sale_router
from app.api.web_session import router as web_auth_router
from app.core.database import get_db
from app.core.responses import ApiResponse, ErrorDetail, error_response
from app.modules.admin.api_ad01_get_admin_session import view as ad01
from app.modules.admin.api_ad02_get_admin_overview import view as ad02
from app.modules.admin.api_ad03_list_sales import view as ad03
from app.modules.admin.api_ad04_list_sale_care_evaluations import view as ad04
from app.modules.admin.api_ad05_list_contract_creation_requests import view as ad05
from app.modules.admin.api_ad06_get_contract_creation_request import view as ad06
from app.modules.admin.api_ad07_decide_contract_creation_request import view as ad07
from app.modules.admin.api_ad08_list_projects import view as ad08
from app.modules.admin.api_ad09_get_project_detail import view as ad09
from app.modules.admin.api_ad10_list_project_requests import view as ad10
from app.modules.admin.api_ad11_get_project_request import view as ad11
from app.modules.admin.api_ad12_list_technicians import view as ad12
from app.modules.admin.api_ad13_assign_project_request_technician import view as ad13
from app.modules.admin.api_ad14_list_visit_schedule_change_requests import view as ad14
from app.modules.admin.api_ad15_get_visit_schedule_change_request import view as ad15
from app.modules.admin.api_ad16_decide_visit_schedule_change_request import view as ad16
from app.modules.admin.api_ad17_list_site_visit_location_reviews import view as ad17
from app.modules.admin.api_ad18_get_site_visit_location_review import view as ad18
from app.modules.admin.api_ad19_decide_site_visit_location_review import view as ad19
from app.modules.admin.api_ad20_list_visit_feedback import view as ad20
from app.modules.admin.api_ad21_list_admin_notifications import view as ad21
from app.modules.admin.api_ad22_mark_admin_notification_read import view as ad22
from app.modules.admin.api_ad23_list_ai_findings import view as ad23
from app.modules.admin.api_ad24_get_ai_finding import view as ad24
from app.modules.admin.api_ad25_list_ai_instruction_requests import view as ad25
from app.modules.admin.api_ad26_get_ai_instruction_request import view as ad26
from app.modules.admin.api_ad27_issue_ai_instruction import view as ad27
from app.modules.admin.api_ad28_create_employee.models import CreateEmployeeRequest
from app.modules.admin.api_ad28_create_employee.view import create_employee
from app.modules.admin.api_ad29_list_employees.view import list_employees
from app.modules.admin.api_ad30_get_employee.view import get_employee
from app.modules.admin.api_ad31_update_employee.view import update_employee
from app.modules.admin.api_ad32_list_leads.view import list_leads
from app.modules.admin.api_ad33_get_lead.view import get_lead
from app.modules.admin.api_ad34_list_lead_communications.view import list_lead_communications
from app.modules.admin.api_ad35_get_communication.view import get_communication
from app.modules.admin.api_ad36_list_lead_follow_ups.view import list_lead_follow_ups
from app.modules.admin.api_ad37_list_contracts.view import list_contracts
from app.modules.admin.api_ad38_get_contract.view import get_contract
from app.modules.admin.api_ad39_list_customers.view import list_customers
from app.modules.admin.api_ad40_get_customer.view import get_customer
from app.modules.admin.api_ad41_list_visit_schedules.view import list_visit_schedules
from app.modules.admin.api_ad42_get_visit_schedule.view import get_visit_schedule
from app.modules.admin.api_ad43_get_project_timeline.view import get_project_timeline
from app.modules.admin.api_ad44_list_site_visits.view import list_site_visits
from app.modules.admin.api_ad45_get_site_visit.view import get_site_visit
from app.modules.admin.api_ad46_get_construction_progress.view import get_construction_progress
from app.modules.admin.api_ad47_get_construction_report.view import get_construction_report
from app.modules.admin.api_ad48_get_installation_progress.view import get_installation_progress
from app.modules.admin.api_ad49_list_service_schedules.view import list_service_schedules
from app.modules.admin.api_ad50_get_service_schedule.view import get_service_schedule
from app.modules.admin.api_ad51_list_project_service_history.view import (
    list_project_service_history,
)
from app.modules.admin.api_ad52_list_audit_logs.view import list_audit_logs
from app.modules.admin.api_ad53_get_ai_instruction_execution.view import (
    get_ai_instruction_execution,
)
from app.modules.admin.api_ad54_bulk_create_leads.view import bulk_create_leads
from app.modules.admin.api_ad55_assign_leads.view import assign_leads
from app.modules.admin.api_ad56_list_customer_registrations.view import (
    list_customer_registrations,
)
from app.modules.admin.api_ad57_decide_customer_registration.view import (
    decide_customer_registration,
)
from app.modules.admin.api_ad58_list_ai_chat_sessions.view import (
    list_ai_chat_sessions,
)
from app.modules.admin.api_ad59_get_ai_chat_messages.view import (
    get_ai_chat_messages,
)
from app.modules.admin.api_ad60_send_ai_chat_message.view import (
    send_ai_chat_message,
)
from app.modules.admin.api_ad61_notify_ai_chat_message.view import (
    notify_ai_chat_message,
)
from app.modules.admin.api_ad62_stream_ai_chat_message.view import (
    stream_ai_chat_message,
)
from app.modules.admin.api_ad63_update_ai_chat_session.view import (
    update_ai_chat_session,
)
from app.modules.admin.api_ad64_delete_ai_chat_session.view import (
    delete_ai_chat_session,
)
from app.modules.admin.api_ad65_get_ai_chat_briefing.view import (
    get_ai_chat_briefing,
)
from app.modules.admin.shared import get_global_admin
from app.modules.auth.api_au01_login.models import LoginRequest
from app.modules.auth.api_au01_login.view import login
from app.modules.auth.api_au02_refresh.models import RefreshRequest
from app.modules.auth.api_au02_refresh.view import refresh_tokens
from app.modules.engineer.api_en01_get_engineer_session.view import get_engineer_session
from app.modules.engineer.api_en02_get_engineer_overview.view import get_engineer_overview
from app.modules.engineer.api_en03_list_engineer_projects.view import list_engineer_projects
from app.modules.engineer.api_en04_get_engineer_project.view import get_engineer_project
from app.modules.engineer.api_en05_get_site_location.view import get_site_location
from app.modules.engineer.api_en06_update_site_location.view import update_site_location
from app.modules.engineer.api_en07_list_project_visit_schedules.view import (
    list_project_visit_schedules,
)
from app.modules.engineer.api_en09_get_visit_schedule.view import (
    get_visit_schedule as get_engineer_visit_schedule,
)
from app.modules.engineer.api_en12_get_site_visit.view import (
    get_site_visit as get_engineer_site_visit,
)
from app.modules.engineer.api_en17_get_installation_plan.view import get_installation_plan
from app.modules.engineer.api_en23_list_service_schedules.view import (
    list_service_schedules as list_engineer_service_schedules,
)
from app.modules.engineer.api_en24_get_service_schedule.view import (
    get_service_schedule as get_engineer_service_schedule,
)
from app.modules.engineer.api_en25_list_engineer_notifications.view import (
    list_engineer_notifications,
)
from app.modules.engineer.api_en26_mark_engineer_notification_read.view import (
    mark_engineer_notification_read,
)
from app.utils.authorization import AuthenticatedPrincipal

router = APIRouter(prefix="/api/v1")
router.include_router(first_login_router)
router.include_router(web_auth_router)
router.include_router(push_devices_router)
router.include_router(owner_router)
router.include_router(chat_router)
router.include_router(service_router)
router.include_router(qt_kt_workflow_router)
router.include_router(commercial_router)
router.include_router(installation_templates_router)


# Tiếp nhận yêu cầu đăng nhập công khai và chuyển cho View xác thực.
@router.post("/auth/login", tags=["auth"], response_model=ApiResponse)
def login_endpoint(
    payload: LoginRequest,
    request: Request,
    response: Response,
    db: Annotated[Session, Depends(get_db)],
) -> ApiResponse | JSONResponse:
    result = login(
        payload,
        db,
        request.app.state.settings,
        request.headers.get("x-real-ip", request.client.host if request.client else "unknown"),
    )
    if isinstance(result, JSONResponse):
        result.headers["Cache-Control"] = "no-store"
    else:
        response.headers["Cache-Control"] = "no-store"
    return result


# Tiếp nhận refresh token và cấp một cặp token mới cho phiên thiết bị.
@router.post("/auth/refresh", tags=["auth"], response_model=ApiResponse)
def refresh_endpoint(
    payload: RefreshRequest,
    request: Request,
    response: Response,
    db: Annotated[Session, Depends(get_db)],
) -> ApiResponse | JSONResponse:
    result = refresh_tokens(payload, db, request.app.state.settings)
    if isinstance(result, JSONResponse):
        result.headers["Cache-Control"] = "no-store"
    else:
        response.headers["Cache-Control"] = "no-store"
    return result


# Đăng ký các endpoint Admin theo thứ tự API trong contract.
router.add_api_route(
    "/admin/session",
    ad01.admin_session,
    methods=["GET"],
    response_model=ApiResponse,
    status_code=200,
    tags=["admin"],
)
router.add_api_route(
    "/admin/overview",
    ad02.admin_overview,
    methods=["GET"],
    response_model=ApiResponse,
    status_code=200,
    tags=["admin"],
)
router.add_api_route(
    "/admin/sales",
    ad03.list_sales,
    methods=["GET"],
    response_model=ApiResponse,
    status_code=200,
    tags=["admin"],
)
router.add_api_route(
    "/admin/sales/{saleId}/care-evaluations",
    ad04.list_care_evaluations,
    methods=["GET"],
    response_model=ApiResponse,
    status_code=200,
    tags=["admin"],
)
router.add_api_route(
    "/admin/contract-creation-requests",
    ad05.list_contract_requests,
    methods=["GET"],
    response_model=ApiResponse,
    status_code=200,
    tags=["admin"],
)
router.add_api_route(
    "/admin/contract-creation-requests/{requestId}",
    ad06.get_contract_request,
    methods=["GET"],
    response_model=ApiResponse,
    status_code=200,
    tags=["admin"],
)
router.add_api_route(
    "/admin/contract-creation-requests/{requestId}/decision",
    ad07.decide_contract_request,
    methods=["POST"],
    response_model=ApiResponse,
    status_code=200,
    tags=["admin"],
)
router.add_api_route(
    "/admin/projects",
    ad08.list_projects,
    methods=["GET"],
    response_model=ApiResponse,
    status_code=200,
    tags=["admin"],
)
router.add_api_route(
    "/admin/projects/{projectId}",
    ad09.get_project_detail,
    methods=["GET"],
    response_model=ApiResponse,
    status_code=200,
    tags=["admin"],
)
router.add_api_route(
    "/admin/project-requests",
    ad10.list_project_requests,
    methods=["GET"],
    response_model=ApiResponse,
    status_code=200,
    tags=["admin"],
)
router.add_api_route(
    "/admin/project-requests/{requestId}",
    ad11.get_project_request,
    methods=["GET"],
    response_model=ApiResponse,
    status_code=200,
    tags=["admin"],
)
router.add_api_route(
    "/admin/technicians",
    ad12.list_technicians,
    methods=["GET"],
    response_model=ApiResponse,
    status_code=200,
    tags=["admin"],
)
router.add_api_route(
    "/admin/project-requests/{requestId}/assignments",
    ad13.assign_project_request,
    methods=["POST"],
    response_model=ApiResponse,
    status_code=201,
    tags=["admin"],
)
router.add_api_route(
    "/admin/visit-schedule-change-requests",
    ad14.list_schedule_change_requests,
    methods=["GET"],
    response_model=ApiResponse,
    status_code=200,
    tags=["admin"],
)
router.add_api_route(
    "/admin/visit-schedule-change-requests/{requestId}",
    ad15.get_schedule_change_request,
    methods=["GET"],
    response_model=ApiResponse,
    status_code=200,
    tags=["admin"],
)
router.add_api_route(
    "/admin/visit-schedule-change-requests/{requestId}/decision",
    ad16.decide_schedule_change,
    methods=["POST"],
    response_model=ApiResponse,
    status_code=200,
    tags=["admin"],
)
router.add_api_route(
    "/admin/site-visit-location-reviews",
    ad17.list_location_reviews,
    methods=["GET"],
    response_model=ApiResponse,
    status_code=200,
    tags=["admin"],
)
router.add_api_route(
    "/admin/site-visit-location-reviews/{siteVisitId}",
    ad18.get_location_review,
    methods=["GET"],
    response_model=ApiResponse,
    status_code=200,
    tags=["admin"],
)
router.add_api_route(
    "/admin/site-visit-location-reviews/{siteVisitId}/decision",
    ad19.decide_location_review,
    methods=["POST"],
    response_model=ApiResponse,
    status_code=200,
    tags=["admin"],
)
router.add_api_route(
    "/admin/visit-feedback",
    ad20.list_visit_feedback,
    methods=["GET"],
    response_model=ApiResponse,
    status_code=200,
    tags=["admin"],
)
router.add_api_route(
    "/admin/notifications",
    ad21.list_admin_notifications,
    methods=["GET"],
    response_model=ApiResponse,
    status_code=200,
    tags=["admin"],
)
router.add_api_route(
    "/admin/notifications/{notificationId}/read",
    ad22.mark_notification_read,
    methods=["POST"],
    response_model=ApiResponse,
    status_code=200,
    tags=["admin"],
)
router.add_api_route(
    "/admin/ai/findings",
    ad23.list_ai_findings,
    methods=["GET"],
    response_model=ApiResponse,
    status_code=200,
    tags=["admin"],
)
router.add_api_route(
    "/admin/ai/findings/{findingId}",
    ad24.get_ai_finding,
    methods=["GET"],
    response_model=ApiResponse,
    status_code=200,
    tags=["admin"],
)
router.add_api_route(
    "/admin/ai/instruction-requests",
    ad25.list_ai_instruction_requests,
    methods=["GET"],
    response_model=ApiResponse,
    status_code=200,
    tags=["admin"],
)
router.add_api_route(
    "/admin/ai/instruction-requests/{requestId}",
    ad26.get_ai_instruction_request,
    methods=["GET"],
    response_model=ApiResponse,
    status_code=200,
    tags=["admin"],
)
router.add_api_route(
    "/admin/ai/instruction-requests/{requestId}/instructions",
    ad27.issue_ai_instruction,
    methods=["POST"],
    response_model=ApiResponse,
    status_code=201,
    tags=["admin"],
)
router.add_api_route(
    "/admin/ai/chat/sessions",
    list_ai_chat_sessions,
    methods=["GET"],
    response_model=ApiResponse,
    status_code=200,
    tags=["admin"],
)
router.add_api_route(
    "/admin/ai/chat/sessions/{sessionId}/messages",
    get_ai_chat_messages,
    methods=["GET"],
    response_model=ApiResponse,
    status_code=200,
    tags=["admin"],
)
router.add_api_route(
    "/admin/ai/chat/sessions/messages",
    send_ai_chat_message,
    methods=["POST"],
    response_model=ApiResponse,
    status_code=200,
    tags=["admin"],
)
router.add_api_route(
    "/admin/ai/chat/messages/{messageId}/notify",
    notify_ai_chat_message,
    methods=["POST"],
    response_model=ApiResponse,
    status_code=200,
    tags=["admin"],
)
router.add_api_route(
    "/admin/ai/chat/sessions/messages/stream",
    stream_ai_chat_message,
    methods=["POST"],
    response_model=None,
    status_code=200,
    tags=["admin"],
)
router.add_api_route(
    "/admin/ai/chat/briefing",
    get_ai_chat_briefing,
    methods=["GET"],
    response_model=ApiResponse,
    status_code=200,
    tags=["admin"],
)
router.add_api_route(
    "/admin/ai/chat/sessions/{sessionId}",
    update_ai_chat_session,
    methods=["PATCH"],
    response_model=ApiResponse,
    status_code=200,
    tags=["admin"],
)
router.add_api_route(
    "/admin/ai/chat/sessions/{sessionId}",
    delete_ai_chat_session,
    methods=["DELETE"],
    response_model=ApiResponse,
    status_code=200,
    tags=["admin"],
)


# Tiếp nhận yêu cầu Admin tạo account nhân viên SALE hoặc TECHNICIAN.
@router.post(
    "/admin/employees",
    tags=["admin"],
    response_model=ApiResponse,
    status_code=201,
)
def create_employee_endpoint(
    payload: CreateEmployeeRequest,
    request: Request,
    response: Response,
    db: Annotated[Session, Depends(get_db)],
    principal: Annotated[AuthenticatedPrincipal, Depends(get_global_admin)],
    idempotency_key: Annotated[str | None, Header(alias="Idempotency-Key")] = None,
) -> ApiResponse | JSONResponse:
    settings = request.app.state.settings
    if idempotency_key is None or not _is_valid_idempotency_key(idempotency_key):
        return error_response(
            status_code=400,
            business_code=settings.constants.idempotency_key_required,
            message="Thiếu hoặc sai Idempotency-Key.",
            errors=[
                ErrorDetail(
                    field="Idempotency-Key",
                    code=settings.constants.idempotency_key_required,
                    message="Gửi key duy nhất gồm 1 đến 128 ký tự ASCII hiển thị.",
                )
            ],
            headers={"Cache-Control": "no-store"},
            settings=settings,
        )
    result = create_employee(
        payload,
        db,
        actor_id=principal.user_id,
        actor_role=principal.role,
        idempotency_key=idempotency_key,
        settings=settings,
    )
    if isinstance(result, JSONResponse):
        result.headers["Cache-Control"] = "no-store"
    else:
        response.headers["Cache-Control"] = "no-store"
    return result


# Chỉ chấp nhận Idempotency-Key ASCII hiển thị, không có khoảng trắng điều khiển.
def _is_valid_idempotency_key(value: str) -> bool:
    return 1 <= len(value) <= 128 and all(0x21 <= ord(char) <= 0x7E for char in value)


# Gắn các API mới có nguồn dữ liệu thật vào router Admin v1.
router.add_api_route(
    "/admin/employees",
    list_employees,
    methods=["GET"],
    response_model=ApiResponse,
    status_code=200,
    tags=["admin"],
)
router.add_api_route(
    "/admin/employees/{employeeId}",
    get_employee,
    methods=["GET"],
    response_model=ApiResponse,
    status_code=200,
    tags=["admin"],
)
router.add_api_route(
    "/admin/employees/{employeeId}",
    update_employee,
    methods=["PATCH"],
    response_model=ApiResponse,
    status_code=200,
    tags=["admin"],
)
router.add_api_route(
    "/admin/leads",
    list_leads,
    methods=["GET"],
    response_model=ApiResponse,
    status_code=200,
    tags=["admin"],
)
router.add_api_route(
    "/admin/leads/bulk",
    bulk_create_leads,
    methods=["POST"],
    response_model=ApiResponse,
    status_code=200,
    tags=["admin"],
)
router.add_api_route(
    "/admin/leads/assignments",
    assign_leads,
    methods=["POST"],
    response_model=ApiResponse,
    status_code=200,
    tags=["admin"],
)
router.add_api_route(
    "/admin/customer-registrations",
    list_customer_registrations,
    methods=["GET"],
    response_model=ApiResponse,
    status_code=200,
    tags=["admin"],
)
router.add_api_route(
    "/admin/customer-registrations/{registrationId}/decision",
    decide_customer_registration,
    methods=["POST"],
    response_model=ApiResponse,
    status_code=200,
    tags=["admin"],
)
router.add_api_route(
    "/admin/leads/{leadId}",
    get_lead,
    methods=["GET"],
    response_model=ApiResponse,
    status_code=200,
    tags=["admin"],
)
router.add_api_route(
    "/admin/visit-schedules",
    list_visit_schedules,
    methods=["GET"],
    response_model=ApiResponse,
    status_code=200,
    tags=["admin"],
)
router.add_api_route(
    "/admin/visit-schedules/{scheduleId}",
    get_visit_schedule,
    methods=["GET"],
    response_model=ApiResponse,
    status_code=200,
    tags=["admin"],
)
router.add_api_route(
    "/admin/projects/{projectId}/timeline",
    get_project_timeline,
    methods=["GET"],
    response_model=ApiResponse,
    status_code=200,
    tags=["admin"],
)
router.add_api_route(
    "/admin/projects/{projectId}/site-visits",
    list_site_visits,
    methods=["GET"],
    response_model=ApiResponse,
    status_code=200,
    tags=["admin"],
)
router.add_api_route(
    "/admin/site-visits/{siteVisitId}",
    get_site_visit,
    methods=["GET"],
    response_model=ApiResponse,
    status_code=200,
    tags=["admin"],
)
router.add_api_route(
    "/admin/audit-logs",
    list_audit_logs,
    methods=["GET"],
    response_model=ApiResponse,
    status_code=200,
    tags=["admin"],
)
router.add_api_route(
    "/admin/ai/instructions/{instructionId}/execution",
    get_ai_instruction_execution,
    methods=["GET"],
    response_model=ApiResponse,
    status_code=200,
    tags=["admin"],
)

router.add_api_route(
    "/admin/leads/{leadId}/communications",
    list_lead_communications,
    methods=["GET"],
    response_model=ApiResponse,
    status_code=200,
    tags=["admin"],
)
router.add_api_route(
    "/admin/communications/{communicationId}",
    get_communication,
    methods=["GET"],
    response_model=ApiResponse,
    status_code=200,
    tags=["admin"],
)
router.add_api_route(
    "/admin/leads/{leadId}/follow-ups",
    list_lead_follow_ups,
    methods=["GET"],
    response_model=ApiResponse,
    status_code=200,
    tags=["admin"],
)
router.add_api_route(
    "/admin/contracts",
    list_contracts,
    methods=["GET"],
    response_model=ApiResponse,
    status_code=200,
    tags=["admin"],
)
router.add_api_route(
    "/admin/contracts/{contractId}",
    get_contract,
    methods=["GET"],
    response_model=ApiResponse,
    status_code=200,
    tags=["admin"],
)
router.add_api_route(
    "/admin/customers",
    list_customers,
    methods=["GET"],
    response_model=ApiResponse,
    status_code=200,
    tags=["admin"],
)
router.add_api_route(
    "/admin/customers/{customerId}",
    get_customer,
    methods=["GET"],
    response_model=ApiResponse,
    status_code=200,
    tags=["admin"],
)
router.add_api_route(
    "/admin/projects/{projectId}/sites/{siteId}/construction",
    get_construction_progress,
    methods=["GET"],
    response_model=ApiResponse,
    status_code=200,
    tags=["admin"],
)
router.add_api_route(
    "/admin/projects/{projectId}/sites/{siteId}/construction-report",
    get_construction_report,
    methods=["GET"],
    response_model=ApiResponse,
    status_code=200,
    tags=["admin"],
)
router.add_api_route(
    "/admin/projects/{projectId}/sites/{siteId}/installation",
    get_installation_progress,
    methods=["GET"],
    response_model=ApiResponse,
    status_code=200,
    tags=["admin"],
)
router.add_api_route(
    "/admin/maintenance-schedules",
    list_service_schedules,
    methods=["GET"],
    response_model=ApiResponse,
    status_code=200,
    tags=["admin"],
)
router.add_api_route(
    "/admin/maintenance-schedules/{scheduleId}",
    get_service_schedule,
    methods=["GET"],
    response_model=ApiResponse,
    status_code=200,
    tags=["admin"],
)
router.add_api_route(
    "/admin/projects/{projectId}/maintenance-history",
    list_project_service_history,
    methods=["GET"],
    response_model=ApiResponse,
    status_code=200,
    tags=["admin"],
)

# Đăng ký các command nghiệp vụ của Sale và Kỹ thuật sau nhóm Admin.
router.include_router(sale_router)
router.include_router(media_router)
router.include_router(engineer_router)
router.include_router(guest_router)

# Đăng ký các API Engineer đọc dữ liệu và cập nhật vị trí theo contract.
router.add_api_route(
    "/engineer/session",
    get_engineer_session,
    methods=["GET"],
    response_model=ApiResponse,
    status_code=200,
    tags=["engineer"],
)
router.add_api_route(
    "/engineer/overview",
    get_engineer_overview,
    methods=["GET"],
    response_model=ApiResponse,
    status_code=200,
    tags=["engineer"],
)
router.add_api_route(
    "/engineer/projects",
    list_engineer_projects,
    methods=["GET"],
    response_model=ApiResponse,
    status_code=200,
    tags=["engineer"],
)
router.add_api_route(
    "/engineer/projects/{projectId}",
    get_engineer_project,
    methods=["GET"],
    response_model=ApiResponse,
    status_code=200,
    tags=["engineer"],
)
router.add_api_route(
    "/engineer/projects/{projectId}/sites/{siteId}/location",
    get_site_location,
    methods=["GET"],
    response_model=ApiResponse,
    status_code=200,
    tags=["engineer"],
)
router.add_api_route(
    "/engineer/projects/{projectId}/sites/{siteId}/location",
    update_site_location,
    methods=["PATCH"],
    response_model=ApiResponse,
    status_code=200,
    tags=["engineer"],
)
router.add_api_route(
    "/engineer/projects/{projectId}/visit-schedules",
    list_project_visit_schedules,
    methods=["GET"],
    response_model=ApiResponse,
    status_code=200,
    tags=["engineer"],
)
router.add_api_route(
    "/engineer/visit-schedules/{scheduleId}",
    get_engineer_visit_schedule,
    methods=["GET"],
    response_model=ApiResponse,
    status_code=200,
    tags=["engineer"],
)
router.add_api_route(
    "/engineer/site-visits/{siteVisitId}",
    get_engineer_site_visit,
    methods=["GET"],
    response_model=ApiResponse,
    status_code=200,
    tags=["engineer"],
)
router.add_api_route(
    "/engineer/projects/{projectId}/installation-plan",
    get_installation_plan,
    methods=["GET"],
    response_model=ApiResponse,
    status_code=200,
    tags=["engineer"],
)
router.add_api_route(
    "/engineer/service-schedules",
    list_engineer_service_schedules,
    methods=["GET"],
    response_model=ApiResponse,
    status_code=200,
    tags=["engineer"],
)
router.add_api_route(
    "/engineer/service-schedules/{serviceScheduleId}",
    get_engineer_service_schedule,
    methods=["GET"],
    response_model=ApiResponse,
    status_code=200,
    tags=["engineer"],
)
router.add_api_route(
    "/engineer/notifications",
    list_engineer_notifications,
    methods=["GET"],
    response_model=ApiResponse,
    status_code=200,
    tags=["engineer"],
)
router.add_api_route(
    "/engineer/notifications/{notificationId}/read",
    mark_engineer_notification_read,
    methods=["POST"],
    response_model=ApiResponse,
    status_code=200,
    tags=["engineer"],
)
