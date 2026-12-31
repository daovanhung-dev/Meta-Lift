"""Router tổng hợp 32 API Sale theo thứ tự trong contract."""

from fastapi import APIRouter

from app.core.responses import ApiResponse
from app.modules.sale.api_sl01_get_sale_session.view import get_sale_session
from app.modules.sale.api_sl02_get_sale_overview.view import get_sale_overview
from app.modules.sale.api_sl03_list_sale_leads.view import list_sale_leads
from app.modules.sale.api_sl04_create_lead.view import create_lead
from app.modules.sale.api_sl05_get_sale_lead.view import get_sale_lead
from app.modules.sale.api_sl06_update_lead.view import update_lead
from app.modules.sale.api_sl07_list_sale_conversations.view import list_sale_conversations
from app.modules.sale.api_sl08_create_conversation.view import create_conversation
from app.modules.sale.api_sl09_get_sale_conversation.view import get_sale_conversation
from app.modules.sale.api_sl10_get_sale_operation.view import get_sale_operation
from app.modules.sale.api_sl11_list_sale_care_evaluations.view import list_sale_care_evaluations
from app.modules.sale.api_sl12_get_sale_care_evaluation.view import get_sale_care_evaluation
from app.modules.sale.api_sl13_list_sale_insights.view import list_sale_insights
from app.modules.sale.api_sl14_get_sale_insight.view import get_sale_insight
from app.modules.sale.api_sl16_upload_signing_photo.view import upload_signing_photo
from app.modules.sale.api_sl17_list_sale_contract_requests.view import list_sale_contract_requests
from app.modules.sale.api_sl18_create_contract_request.view import create_contract_request
from app.modules.sale.api_sl19_get_sale_contract_request.view import get_sale_contract_request
from app.modules.sale.api_sl20_resubmit_contract_request.view import resubmit_contract_request
from app.modules.sale.api_sl21_list_sale_signing_records.view import list_sale_signing_records
from app.modules.sale.api_sl22_schedule_contract_signing.view import schedule_contract_signing
from app.modules.sale.api_sl23_get_sale_signing_record.view import get_sale_signing_record
from app.modules.sale.api_sl24_confirm_contract_signing.view import confirm_contract_signing
from app.modules.sale.api_sl25_list_sale_projects.view import list_sale_projects
from app.modules.sale.api_sl26_get_sale_project.view import get_sale_project
from app.modules.sale.api_sl27_link_customer_account.view import link_customer_account
from app.modules.sale.api_sl28_list_sale_project_requests.view import list_sale_project_requests
from app.modules.sale.api_sl29_create_project_request.view import create_project_request
from app.modules.sale.api_sl30_get_sale_project_request.view import get_sale_project_request
from app.modules.sale.api_sl31_list_sale_notifications.view import list_sale_notifications
from app.modules.sale.api_sl32_mark_sale_notification_read.view import mark_sale_notification_read
from app.modules.sale.api_sl33_list_sale_lead_follow_ups.view import list_sale_lead_follow_ups
from app.modules.sale.api_sl34_create_sale_lead_follow_up.view import create_sale_lead_follow_up
from app.modules.sale.api_sl35_update_sale_follow_up.view import update_sale_follow_up
from app.modules.sale.api_sl36_list_sale_project_visit_schedules.view import (
    list_sale_project_visit_schedules,
)

router = APIRouter(prefix="/sale", tags=["sale"])

router.add_api_route("/session", get_sale_session, methods=["GET"], response_model=ApiResponse)
router.add_api_route("/overview", get_sale_overview, methods=["GET"], response_model=ApiResponse)
router.add_api_route("/leads", list_sale_leads, methods=["GET"], response_model=ApiResponse)

router.add_api_route(
    "/leads",
    create_lead,
    methods=["POST"],
    response_model=ApiResponse,
    status_code=201,
    tags=["sale"],
)
router.add_api_route(
    "/leads/{leadId}",
    get_sale_lead,
    methods=["GET"],
    response_model=ApiResponse,
    status_code=200,
    tags=["sale"],
)
router.add_api_route(
    "/leads/{leadId}/conversations",
    list_sale_conversations,
    methods=["GET"],
    response_model=ApiResponse,
    status_code=200,
    tags=["sale"],
)
router.add_api_route(
    "/leads/{leadId}",
    update_lead,
    methods=["PATCH"],
    response_model=ApiResponse,
    status_code=200,
    tags=["sale"],
)
router.add_api_route(
    "/conversations/{conversationId}",
    get_sale_conversation,
    methods=["GET"],
    response_model=ApiResponse,
    status_code=200,
    tags=["sale"],
)
router.add_api_route(
    "/operations/{operationId}",
    get_sale_operation,
    methods=["GET"],
    response_model=ApiResponse,
    status_code=200,
    tags=["sale"],
)
router.add_api_route(
    "/leads/{leadId}/care-evaluations",
    list_sale_care_evaluations,
    methods=["GET"],
    response_model=ApiResponse,
    status_code=200,
    tags=["sale"],
)
router.add_api_route(
    "/care-evaluations/{evaluationId}",
    get_sale_care_evaluation,
    methods=["GET"],
    response_model=ApiResponse,
    status_code=200,
    tags=["sale"],
)
router.add_api_route(
    "/leads/{leadId}/insights",
    list_sale_insights,
    methods=["GET"],
    response_model=ApiResponse,
    status_code=200,
    tags=["sale"],
)
router.add_api_route(
    "/insights/{insightId}",
    get_sale_insight,
    methods=["GET"],
    response_model=ApiResponse,
    status_code=200,
    tags=["sale"],
)
router.add_api_route(
    "/contract-creation-requests",
    list_sale_contract_requests,
    methods=["GET"],
    response_model=ApiResponse,
    status_code=200,
    tags=["sale"],
)
router.add_api_route(
    "/leads/{leadId}/conversations",
    create_conversation,
    methods=["POST"],
    response_model=ApiResponse,
    status_code=202,
    tags=["sale"],
)
router.add_api_route(
    "/contract-creation-requests/{requestId}",
    get_sale_contract_request,
    methods=["GET"],
    response_model=ApiResponse,
    status_code=200,
    tags=["sale"],
)
router.add_api_route(
    "/signing-records",
    list_sale_signing_records,
    methods=["GET"],
    response_model=ApiResponse,
    status_code=200,
    tags=["sale"],
)
router.add_api_route(
    "/contract-creation-requests",
    create_contract_request,
    methods=["POST"],
    response_model=ApiResponse,
    status_code=201,
    tags=["sale"],
)
router.add_api_route(
    "/signing-records/{recordId}",
    get_sale_signing_record,
    methods=["GET"],
    response_model=ApiResponse,
    status_code=200,
    tags=["sale"],
)
router.add_api_route(
    "/projects",
    list_sale_projects,
    methods=["GET"],
    response_model=ApiResponse,
    status_code=200,
    tags=["sale"],
)
router.add_api_route(
    "/projects/{projectId}",
    get_sale_project,
    methods=["GET"],
    response_model=ApiResponse,
    status_code=200,
    tags=["sale"],
)
router.add_api_route(
    "/contract-creation-requests/{requestId}/resubmissions",
    resubmit_contract_request,
    methods=["POST"],
    response_model=ApiResponse,
    status_code=200,
    tags=["sale"],
)
router.add_api_route(
    "/project-requests",
    list_sale_project_requests,
    methods=["GET"],
    response_model=ApiResponse,
    status_code=200,
    tags=["sale"],
)
router.add_api_route(
    "/contract-creation-requests/{requestId}/signing-records",
    schedule_contract_signing,
    methods=["POST"],
    response_model=ApiResponse,
    status_code=200,
    tags=["sale"],
)
router.add_api_route(
    "/project-requests/{requestId}",
    get_sale_project_request,
    methods=["GET"],
    response_model=ApiResponse,
    status_code=200,
    tags=["sale"],
)
router.add_api_route(
    "/notifications",
    list_sale_notifications,
    methods=["GET"],
    response_model=ApiResponse,
    status_code=200,
    tags=["sale"],
)
router.add_api_route(
    "/notifications/{notificationId}/read",
    mark_sale_notification_read,
    methods=["POST"],
    response_model=ApiResponse,
    status_code=200,
    tags=["sale"],
)
router.add_api_route(
    "/signing-records/{recordId}/confirm",
    confirm_contract_signing,
    methods=["POST"],
    response_model=ApiResponse,
    status_code=200,
    tags=["sale"],
)
router.add_api_route(
    "/signing-records/{recordId}/photos",
    upload_signing_photo,
    methods=["POST"],
    response_model=ApiResponse,
    status_code=201,
    tags=["sale"],
)
router.add_api_route(
    "/projects/{projectId}/customer-links",
    link_customer_account,
    methods=["POST"],
    response_model=ApiResponse,
    status_code=201,
    tags=["sale"],
)
router.add_api_route(
    "/project-requests",
    create_project_request,
    methods=["POST"],
    response_model=ApiResponse,
    status_code=201,
    tags=["sale"],
)
router.add_api_route(
    "/leads/{leadId}/follow-ups",
    list_sale_lead_follow_ups,
    methods=["GET"],
    response_model=ApiResponse,
    status_code=200,
    tags=["sale"],
)
router.add_api_route(
    "/leads/{leadId}/follow-ups",
    create_sale_lead_follow_up,
    methods=["POST"],
    response_model=ApiResponse,
    status_code=201,
    tags=["sale"],
)
router.add_api_route(
    "/follow-ups/{followUpId}",
    update_sale_follow_up,
    methods=["PATCH"],
    response_model=ApiResponse,
    status_code=200,
    tags=["sale"],
)
router.add_api_route(
    "/projects/{projectId}/visit-schedules",
    list_sale_project_visit_schedules,
    methods=["GET"],
    response_model=ApiResponse,
    status_code=200,
    tags=["sale"],
)
