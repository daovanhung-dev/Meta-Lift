"""Kiểm tra contract route và ranh giới quyền của API Admin."""

from uuid import uuid4

import pytest
from fastapi import FastAPI, Request
from pydantic import ValidationError

from app.api.v1 import router as api_v1_router
from app.core.config import Settings
from app.modules.admin.api_ad16_decide_visit_schedule_change_request.models import (
    ReplacementSchedule,
)
from app.modules.admin.api_ad42_get_visit_schedule.view import (
    get_visit_schedule as get_admin_visit_schedule,
)
from app.modules.admin.shared import _sale_scope_error, get_global_admin
from app.modules.engineer.api_en09_get_visit_schedule.view import (
    get_visit_schedule as get_engineer_visit_schedule,
)
from app.utils.authorization import AuthenticatedPrincipal, AuthenticationError


# Đảm bảo toàn bộ API có nguồn dữ liệu thật được gắn đúng path.
def test_implemented_admin_routes_are_registered(app: FastAPI) -> None:
    expected_paths = {
        "/api/v1/admin/session",
        "/api/v1/admin/overview",
        "/api/v1/admin/sales",
        "/api/v1/admin/sales/{saleId}/care-evaluations",
        "/api/v1/admin/contract-creation-requests",
        "/api/v1/admin/contract-creation-requests/{requestId}",
        "/api/v1/admin/contract-creation-requests/{requestId}/decision",
        "/api/v1/admin/projects",
        "/api/v1/admin/projects/{projectId}",
        "/api/v1/admin/project-requests",
        "/api/v1/admin/project-requests/{requestId}",
        "/api/v1/admin/technicians",
        "/api/v1/admin/project-requests/{requestId}/assignments",
        "/api/v1/admin/visit-schedule-change-requests",
        "/api/v1/admin/visit-schedule-change-requests/{requestId}",
        "/api/v1/admin/visit-schedule-change-requests/{requestId}/decision",
        "/api/v1/admin/site-visit-location-reviews",
        "/api/v1/admin/site-visit-location-reviews/{siteVisitId}",
        "/api/v1/admin/site-visit-location-reviews/{siteVisitId}/decision",
        "/api/v1/admin/visit-feedback",
        "/api/v1/admin/notifications",
        "/api/v1/admin/notifications/{notificationId}/read",
        "/api/v1/admin/ai/findings",
        "/api/v1/admin/ai/findings/{findingId}",
        "/api/v1/admin/ai/instruction-requests",
        "/api/v1/admin/ai/instruction-requests/{requestId}",
        "/api/v1/admin/ai/instruction-requests/{requestId}/instructions",
        "/api/v1/admin/ai/chat/sessions",
        "/api/v1/admin/ai/chat/sessions/{sessionId}",
        "/api/v1/admin/ai/chat/sessions/{sessionId}/messages",
        "/api/v1/admin/ai/chat/sessions/messages",
        "/api/v1/admin/ai/chat/sessions/messages/stream",
        "/api/v1/admin/ai/chat/messages/{messageId}/notify",
        "/api/v1/admin/ai/chat/briefing",
        "/api/v1/admin/employees",
        "/api/v1/admin/employees/{employeeId}",
        "/api/v1/admin/leads",
        "/api/v1/admin/leads/bulk",
        "/api/v1/admin/leads/assignments",
        "/api/v1/admin/customer-registrations",
        "/api/v1/admin/customer-registrations/{registrationId}/decision",
        "/api/v1/admin/leads/{leadId}",
        "/api/v1/admin/visit-schedules",
        "/api/v1/admin/visit-schedules/{scheduleId}",
        "/api/v1/admin/projects/{projectId}/timeline",
        "/api/v1/admin/projects/{projectId}/site-visits",
        "/api/v1/admin/site-visits/{siteVisitId}",
        "/api/v1/admin/audit-logs",
        "/api/v1/admin/ai/instructions/{instructionId}/execution",
        "/api/v1/admin/leads/{leadId}/communications",
        "/api/v1/admin/communications/{communicationId}",
        "/api/v1/admin/leads/{leadId}/follow-ups",
        "/api/v1/admin/contracts",
        "/api/v1/admin/contracts/{contractId}",
        "/api/v1/admin/customers",
        "/api/v1/admin/customers/{customerId}",
        "/api/v1/admin/projects/{projectId}/sites/{siteId}/construction",
        "/api/v1/admin/projects/{projectId}/sites/{siteId}/construction-report",
        "/api/v1/admin/projects/{projectId}/sites/{siteId}/installation",
        "/api/v1/admin/sites/{site}/maintenance",
        "/api/v1/admin/maintenance-schedules/{identifier}/review",
        "/api/v1/admin/installation-templates",
        "/api/v1/admin/installation-templates/seed-defaults",
        "/api/v1/admin/installation-templates/{templateId}/activate",
        "/api/v1/admin/projects/{projectId}/installation-template",
        "/api/v1/admin/maintenance-schedules",
        "/api/v1/admin/maintenance-schedules/{scheduleId}",
        "/api/v1/admin/projects/{projectId}/maintenance-history",
        "/api/v1/admin/staff/{user_id}/responsibilities",
        "/api/v1/admin/staff/{user_id}/responsibilities/{responsibility}",
        "/api/v1/admin/price-books",
        "/api/v1/admin/price-books/{price_book_id}",
        "/api/v1/admin/price-books/{price_book_id}/publish",
        "/api/v1/admin/quotations/{quotation_id}/decision",
        "/api/v1/admin/commercial-profile",
    }
    registered_paths = {path for path in app.openapi()["paths"] if path.startswith("/api/v1/admin")}

    assert registered_paths == expected_paths
    assert len(registered_paths) == 75


# Đảm bảo các writer tối thiểu của Sale, Kỹ thuật và Guest đã được đăng ký.
def test_minimum_domain_writer_routes_are_registered(app: FastAPI) -> None:
    paths = app.openapi()["paths"]
    expected_methods = {
        ("/api/v1/sale/leads", "post"),
        ("/api/v1/sale/leads/{leadId}/conversations", "post"),
        ("/api/v1/sale/contract-creation-requests", "post"),
        ("/api/v1/sale/contract-creation-requests/{requestId}/resubmissions", "post"),
        ("/api/v1/sale/contract-creation-requests/{requestId}/signing-records", "post"),
        ("/api/v1/sale/signing-records/{recordId}/confirm", "post"),
        ("/api/v1/sale/projects/{projectId}/customer-links", "post"),
        ("/api/v1/sale/project-requests", "post"),
        ("/api/v1/engineer/projects/{projectId}/visit-schedules", "post"),
        ("/api/v1/engineer/visit-schedules/{scheduleId}/change-requests", "post"),
        ("/api/v1/engineer/visit-schedules/{scheduleId}/site-visits", "post"),
        ("/api/v1/engineer/site-visits/{siteVisitId}/location-checks", "post"),
        ("/api/v1/engineer/site-visits/{siteVisitId}/condition", "put"),
        ("/api/v1/engineer/site-visits/{siteVisitId}/construction-report", "post"),
        ("/api/v1/engineer/projects/{projectId}/technical-contacts", "post"),
        ("/api/v1/engineer/projects/{projectId}/installation-plan/agreement", "put"),
        ("/api/v1/guest/projects/{projectId}/site-visits/{siteVisitId}/feedback", "post"),
    }

    assert all(method in paths[path] for path, method in expected_methods)


# Giữ route chi tiết lịch gắn đúng handler và quyền theo từng vai trò.
def test_visit_schedule_detail_routes_use_role_scoped_handlers(app: FastAPI) -> None:
    route_endpoints = {
        route.path: route.endpoint
        for route in api_v1_router.routes
        if hasattr(route, "path") and hasattr(route, "endpoint")
    }

    assert route_endpoints["/api/v1/admin/visit-schedules/{scheduleId}"] is get_admin_visit_schedule
    assert (
        route_endpoints["/api/v1/engineer/visit-schedules/{scheduleId}"]
        is get_engineer_visit_schedule
    )


# Chặn SALES_MANAGER khỏi endpoint yêu cầu scope toàn cục.
def test_sales_manager_is_denied_global_admin_endpoint(
    app: FastAPI,
    settings: Settings,
) -> None:
    request = Request({"type": "http", "app": app, "headers": []})
    principal = AuthenticatedPrincipal(user_id=uuid4(), role="ADMIN", admin_scope="SALES_MANAGER")

    with pytest.raises(AuthenticationError) as caught:
        get_global_admin(request, principal)

    assert caught.value.status_code == 403
    assert caught.value.business_code == settings.constants.permission_denied


# Chỉ cho phép SALES_MANAGER đọc đánh giá của Sale được giao.
def test_sales_manager_cannot_read_unmanaged_sale(settings: Settings) -> None:
    managed_sale_id = uuid4()
    requested_sale_id = uuid4()
    principal = AuthenticatedPrincipal(
        user_id=uuid4(),
        role="ADMIN",
        admin_scope="SALES_MANAGER",
        managed_sale_ids=(managed_sale_id,),
    )

    response = _sale_scope_error(principal, requested_sale_id, settings)

    assert response is not None
    assert response.status_code == 403
    assert response.body is not None
    assert settings.constants.admin_scope_denied.encode() in response.body


# Từ chối thời điểm replacement thiếu UTC offset.
def test_replacement_schedule_requires_explicit_utc_offset() -> None:
    with pytest.raises(ValidationError):
        ReplacementSchedule.model_validate({"scheduledAt": "2026-12-30T09:00:00", "purpose": "PIT"})
