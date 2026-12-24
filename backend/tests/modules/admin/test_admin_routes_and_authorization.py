"""Kiểm tra contract route và ranh giới quyền của API Admin."""

from uuid import uuid4

import pytest
from fastapi import FastAPI, Request
from pydantic import ValidationError

from app.core.config import Settings
from app.core.security.authorization import AuthenticatedPrincipal, AuthenticationError
from app.modules.admin.api_ad16_decide_visit_schedule_change_request.models import (
    ReplacementSchedule,
)
from app.modules.admin.shared import _sale_scope_error, get_global_admin


# Đảm bảo toàn bộ 28 endpoint Admin được gắn vào API v1 đúng path.
def test_all_admin_contract_routes_are_registered(app: FastAPI) -> None:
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
        "/api/v1/admin/employees",
    }
    registered_paths = {path for path in app.openapi()["paths"] if path.startswith("/api/v1/admin")}

    assert registered_paths == expected_paths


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
