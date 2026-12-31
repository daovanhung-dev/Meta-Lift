"""Đăng ký các API quy trình kỹ thuật."""

from fastapi import APIRouter

from app.core.responses import ApiResponse
from app.modules.qt_kt_workflow.api_wf01_list_my_responsibilities.view import (
    list_my_responsibilities,
)
from app.modules.qt_kt_workflow.api_wf02_list_maintenance_technicians.view import (
    list_maintenance_technicians,
)
from app.modules.qt_kt_workflow.api_wf03_list_technical_technicians.view import (
    list_technical_technicians,
)
from app.modules.qt_kt_workflow.api_wf04_grant_responsibility.view import grant_responsibility
from app.modules.qt_kt_workflow.api_wf05_revoke_responsibility.view import revoke_responsibility
from app.modules.qt_kt_workflow.api_wf06_get_site_workflow.view import get_site_workflow
from app.modules.qt_kt_workflow.api_wf07_create_workflow_task.view import create_workflow_task
from app.modules.qt_kt_workflow.api_wf08_mark_workflow_task_sent.view import mark_workflow_task_sent
from app.modules.qt_kt_workflow.api_wf09_list_my_site_workflows.view import list_my_site_workflows
from app.modules.qt_kt_workflow.api_wf10_list_project_site_workflows.view import (
    list_project_site_workflows,
)
from app.modules.qt_kt_workflow.api_wf11_save_workflow_form.view import save_workflow_form
from app.modules.qt_kt_workflow.api_wf12_decide_workflow_form.view import decide_workflow_form
from app.modules.qt_kt_workflow.api_wf13_list_maintenance_templates.view import (
    list_maintenance_templates,
)
from app.modules.qt_kt_workflow.api_wf14_create_maintenance_template.view import (
    create_maintenance_template,
)
from app.modules.qt_kt_workflow.api_wf15_decide_maintenance_template.view import (
    decide_maintenance_template,
)
from app.modules.qt_kt_workflow.api_wf16_get_maintenance_template.view import (
    get_maintenance_template,
)
from app.modules.qt_kt_workflow.api_wf17_set_measurement_plan.view import set_measurement_plan
from app.modules.qt_kt_workflow.api_wf18_accept_site_for_maintenance.view import (
    accept_site_for_maintenance,
)
from app.modules.qt_kt_workflow.api_wf19_assign_site_technician.view import assign_site_technician
from app.modules.qt_kt_workflow.api_wf20_reconcile_legacy_site.view import reconcile_legacy_site
from app.modules.qt_kt_workflow.api_wf21_complete_site_workflow_step.view import (
    complete_site_workflow_step,
)
from app.modules.qt_kt_workflow.api_wf22_set_contract_amount.view import set_contract_amount
from app.modules.qt_kt_workflow.api_wf23_record_payment.view import record_payment
from app.modules.qt_kt_workflow.api_wf24_get_contract_payment_summary.view import (
    get_contract_payment_summary,
)
from app.modules.qt_kt_workflow.api_wf25_confirm_payment.view import confirm_payment
from app.modules.qt_kt_workflow.api_wf26_record_manual_notice.view import record_manual_notice
from app.modules.qt_kt_workflow.api_wf27_record_site_delivery.view import record_site_delivery
from app.modules.qt_kt_workflow.api_wf28_review_workflow_issues.view import review_workflow_issues
from app.modules.qt_kt_workflow.api_wf29_create_workflow_issue.view import create_workflow_issue
from app.modules.qt_kt_workflow.api_wf30_update_workflow_issue.view import update_workflow_issue
from app.modules.qt_kt_workflow.api_wf31_decide_gap_responsibility.view import (
    decide_gap_responsibility,
)
from app.modules.qt_kt_workflow.api_wf32_seed_maintenance_templates.view import (
    seed_default_maintenance_templates,
)

router = APIRouter(tags=["qt-kt-workflow"])

router.add_api_route(
    "/staff/responsibilities", list_my_responsibilities, methods=["GET"], response_model=ApiResponse
)
router.add_api_route(
    "/workflow/maintenance-technicians",
    list_maintenance_technicians,
    methods=["GET"],
    response_model=ApiResponse,
)
router.add_api_route(
    "/workflow/technical-technicians",
    list_technical_technicians,
    methods=["GET"],
    response_model=ApiResponse,
)
router.add_api_route(
    "/admin/staff/{user_id}/responsibilities",
    grant_responsibility,
    methods=["PUT"],
    response_model=ApiResponse,
)
router.add_api_route(
    "/admin/staff/{user_id}/responsibilities/{responsibility}",
    revoke_responsibility,
    methods=["DELETE"],
    response_model=ApiResponse,
)
router.add_api_route(
    "/sites/{site_id}/workflow", get_site_workflow, methods=["GET"], response_model=ApiResponse
)
router.add_api_route(
    "/sites/{site_id}/workflow/tasks",
    create_workflow_task,
    methods=["POST"],
    response_model=ApiResponse,
    status_code=201,
)
router.add_api_route(
    "/sites/{site_id}/workflow/tasks/{task_id}/sent",
    mark_workflow_task_sent,
    methods=["POST"],
    response_model=ApiResponse,
)
router.add_api_route(
    "/workflow/my/sites", list_my_site_workflows, methods=["GET"], response_model=ApiResponse
)
router.add_api_route(
    "/projects/{project_id}/site-workflows",
    list_project_site_workflows,
    methods=["GET"],
    response_model=ApiResponse,
)
router.add_api_route(
    "/sites/{site_id}/workflow/forms/{form_code}",
    save_workflow_form,
    methods=["PUT"],
    response_model=ApiResponse,
)
router.add_api_route(
    "/sites/{site_id}/workflow/forms/{form_code}/decision",
    decide_workflow_form,
    methods=["POST"],
    response_model=ApiResponse,
)
router.add_api_route(
    "/workflow/maintenance-templates",
    list_maintenance_templates,
    methods=["GET"],
    response_model=ApiResponse,
)
router.add_api_route(
    "/workflow/maintenance-templates",
    create_maintenance_template,
    methods=["POST"],
    response_model=ApiResponse,
    status_code=201,
)
router.add_api_route(
    "/workflow/maintenance-templates/seed-defaults",
    seed_default_maintenance_templates,
    methods=["POST"],
    response_model=ApiResponse,
    status_code=200,
)
router.add_api_route(
    "/workflow/maintenance-templates/{template_id}/decision",
    decide_maintenance_template,
    methods=["POST"],
    response_model=ApiResponse,
)
router.add_api_route(
    "/sites/{site_id}/workflow/maintenance-template",
    get_maintenance_template,
    methods=["GET"],
    response_model=ApiResponse,
)
router.add_api_route(
    "/sites/{site_id}/workflow/measurement-plan",
    set_measurement_plan,
    methods=["PUT"],
    response_model=ApiResponse,
)
router.add_api_route(
    "/sites/{site_id}/workflow/maintenance-acceptance",
    accept_site_for_maintenance,
    methods=["POST"],
    response_model=ApiResponse,
)
router.add_api_route(
    "/sites/{site_id}/workflow/assignments",
    assign_site_technician,
    methods=["POST"],
    response_model=ApiResponse,
)
router.add_api_route(
    "/sites/{site_id}/workflow/reconcile",
    reconcile_legacy_site,
    methods=["POST"],
    response_model=ApiResponse,
)
router.add_api_route(
    "/sites/{site_id}/workflow/steps/{step_number}/complete",
    complete_site_workflow_step,
    methods=["POST"],
    response_model=ApiResponse,
)
router.add_api_route(
    "/contracts/{contract_id}/amount",
    set_contract_amount,
    methods=["PUT"],
    response_model=ApiResponse,
)
router.add_api_route(
    "/contracts/{contract_id}/payments",
    record_payment,
    methods=["POST"],
    response_model=ApiResponse,
    status_code=201,
)
router.add_api_route(
    "/contracts/{contract_id}/payments",
    get_contract_payment_summary,
    methods=["GET"],
    response_model=ApiResponse,
)
router.add_api_route(
    "/contracts/{contract_id}/payments/{receipt_id}/confirm",
    confirm_payment,
    methods=["POST"],
    response_model=ApiResponse,
)
router.add_api_route(
    "/sites/{site_id}/workflow/notices",
    record_manual_notice,
    methods=["POST"],
    response_model=ApiResponse,
    status_code=201,
)
router.add_api_route(
    "/sites/{site_id}/workflow/deliveries",
    record_site_delivery,
    methods=["POST"],
    response_model=ApiResponse,
    status_code=201,
)
router.add_api_route(
    "/sites/{site_id}/workflow/issues/review",
    review_workflow_issues,
    methods=["POST"],
    response_model=ApiResponse,
)
router.add_api_route(
    "/sites/{site_id}/workflow/issues",
    create_workflow_issue,
    methods=["POST"],
    response_model=ApiResponse,
    status_code=201,
)
router.add_api_route(
    "/sites/{site_id}/workflow/issues/{issue_id}",
    update_workflow_issue,
    methods=["PATCH"],
    response_model=ApiResponse,
)
router.add_api_route(
    "/sites/{site_id}/workflow/issues/{issue_id}/gap-decision",
    decide_gap_responsibility,
    methods=["POST"],
    response_model=ApiResponse,
)
