"""Kiểm thử các API Admin mới và permission registry."""

from collections.abc import Iterator
from unittest.mock import Mock
from uuid import UUID

import pytest
from fastapi import FastAPI, Request
from fastapi.testclient import TestClient
from pydantic import ValidationError

from app.core.config import Settings
from app.core.database import get_db
from app.core.security.authorization import AuthenticatedPrincipal, get_active_admin
from app.modules.admin import shared
from app.modules.admin.api_ad30_get_employee import view as employee_detail_view
from app.modules.admin.api_ad31_update_employee import view as employee_update_view
from app.modules.admin.api_ad31_update_employee.models import UpdateEmployeeRequest
from app.modules.admin.api_ad53_get_ai_instruction_execution import (
    view as instruction_execution_view,
)


# Cung cấp TestClient với session giả và principal Admin toàn cục.
@pytest.fixture
def global_admin_client(
    app: FastAPI,
) -> Iterator[TestClient]:
    app.dependency_overrides[get_db] = lambda: Mock()
    app.dependency_overrides[get_active_admin] = lambda: AuthenticatedPrincipal(
        user_id=UUID("550e8400-e29b-41d4-a716-446655440001"), role="ADMIN"
    )
    with TestClient(app) as test_client:
        yield test_client
    app.dependency_overrides.clear()


# Xác nhận danh sách nhân viên được phân trang và che số điện thoại.
def test_employee_list_uses_page_and_masked_phone(
    global_admin_client: TestClient,
    monkeypatch: pytest.MonkeyPatch,
) -> None:
    monkeypatch.setattr(shared, "query_one", lambda *_args, **_kwargs: {"total": 1})
    monkeypatch.setattr(
        shared,
        "query_many",
        lambda *_args, **_kwargs: [
            {
                "employeeId": UUID("550e8400-e29b-41d4-a716-446655440002"),
                "displayName": "Nguyễn An",
                "role": "SALE",
                "username": "nguyen.an",
                "phoneMasked": "+84****67",
                "isActive": True,
            }
        ],
    )

    response = global_admin_client.get("/api/v1/admin/employees?role=SALE&pageSize=1")

    assert response.status_code == 200
    assert response.json()["data"][0]["phoneMasked"] == "+84****67"
    assert response.json()["meta"]["pagination"] == {
        "page": 1,
        "pageSize": 1,
        "total": 1,
        "totalPages": 1,
    }


# SALES_MANAGER chỉ đọc các API hiện có trong permission registry.
def test_sales_manager_cannot_read_new_global_employee_api(
    app: FastAPI,
    monkeypatch: pytest.MonkeyPatch,
) -> None:
    app.dependency_overrides[get_db] = lambda: Mock()
    app.dependency_overrides[get_active_admin] = lambda: AuthenticatedPrincipal(
        user_id=UUID("550e8400-e29b-41d4-a716-446655440003"),
        role="ADMIN",
        admin_scope="SALES_MANAGER",
    )
    monkeypatch.setattr(shared, "query_one", lambda *_args, **_kwargs: {"total": 0})
    monkeypatch.setattr(shared, "query_many", lambda *_args, **_kwargs: [])

    with TestClient(app) as client:
        response = client.get("/api/v1/admin/employees")

    app.dependency_overrides.clear()
    assert response.status_code == 403


# GET employee trả số liệu workload nguồn thật và 404 ngoài tập nhân viên.
def test_employee_detail_returns_not_found_for_non_employee(
    global_admin_client: TestClient,
    monkeypatch: pytest.MonkeyPatch,
) -> None:
    monkeypatch.setattr(employee_detail_view, "query_one", lambda *_args, **_kwargs: None)

    response = global_admin_client.get(
        "/api/v1/admin/employees/550e8400-e29b-41d4-a716-446655440002"
    )

    assert response.status_code == 404
    assert response.json()["success"] is False


# PATCH employee từ chối field ngoài allowlist và request không có thay đổi.
def test_employee_patch_model_rejects_role_and_empty_patch() -> None:
    with pytest.raises(ValidationError):
        UpdateEmployeeRequest.model_validate({"role": "ADMIN"})
    with pytest.raises(ValidationError):
        UpdateEmployeeRequest.model_validate({"reason": "Bàn giao"})


# Audit employee lưu số điện thoại đã che, không lưu định danh đầy đủ.
def test_employee_audit_masks_phone_values() -> None:
    assert employee_update_view._masked_phone("+84901234567") == "+84****67"
    assert employee_update_view._masked_phone(None) is None


# AD31 khóa account, ghi audit và thu hồi phiên khi không còn công việc mở.
def test_employee_patch_deactivates_and_revokes_sessions(
    app: FastAPI,
    settings: Settings,
    monkeypatch: pytest.MonkeyPatch,
) -> None:
    employee_id = UUID("550e8400-e29b-41d4-a716-446655440005")
    account = {
        "id": employee_id,
        "display_name": "Nhân viên A",
        "role": "TECHNICIAN",
        "username": "employee.a",
        "phone": None,
        "is_active": True,
    }
    updated = {
        "employeeId": employee_id,
        "displayName": "Nhân viên A",
        "role": "TECHNICIAN",
        "username": "employee.a",
        "phone": None,
        "isActive": False,
        "updatedAt": "2026-12-24T12:00:00Z",
    }
    query_rows = iter([account, updated])
    revoked = Mock(rowcount=2)
    monkeypatch.setattr(employee_update_view, "_command_start", lambda *_args: None)
    monkeypatch.setattr(employee_update_view, "_command_complete", lambda *_args: None)
    monkeypatch.setattr(
        employee_update_view, "query_one", lambda *_args, **_kwargs: next(query_rows)
    )
    monkeypatch.setattr(employee_update_view, "query_many", lambda *_args, **_kwargs: [])
    execute_query_mock = Mock(return_value=revoked)
    monkeypatch.setattr(employee_update_view, "execute_query", execute_query_mock)
    db = Mock()
    request = Request({"type": "http", "app": app, "headers": []})
    payload = UpdateEmployeeRequest.model_validate({"isActive": False, "reason": "Rời công ty"})

    response = employee_update_view.update_employee(
        employee_id,
        payload,
        request,
        AuthenticatedPrincipal(user_id=UUID("550e8400-e29b-41d4-a716-446655440006"), role="ADMIN"),
        db,
        "employee-update-001",
    )

    assert response["success"] is True
    assert response["data"]["isActive"] is False
    assert response["data"]["sessionsRevoked"] == 2
    audit_changes = execute_query_mock.call_args_list[-1].args[2]["changes"]
    assert '"oldValue": true' in audit_changes
    assert '"newValue": false' in audit_changes
    db.commit.assert_called_once()


# AD31 chặn vô hiệu hóa khi còn assignment đang phụ trách.
def test_employee_patch_blocks_deactivation_with_open_work(
    app: FastAPI,
    settings: Settings,
    monkeypatch: pytest.MonkeyPatch,
) -> None:
    employee_id = UUID("550e8400-e29b-41d4-a716-446655440007")
    monkeypatch.setattr(employee_update_view, "_command_start", lambda *_args: None)
    monkeypatch.setattr(
        employee_update_view,
        "query_one",
        lambda *_args, **_kwargs: {
            "id": employee_id,
            "display_name": "Nhân viên B",
            "role": "TECHNICIAN",
            "username": "employee.b",
            "phone": None,
            "is_active": True,
        },
    )
    monkeypatch.setattr(
        employee_update_view,
        "query_many",
        lambda *_args, **_kwargs: [
            {
                "resourceType": "ASSIGNMENT",
                "resourceId": UUID("550e8400-e29b-41d4-a716-446655440008"),
            }
        ],
    )
    db = Mock()
    request = Request({"type": "http", "app": app, "headers": []})
    payload = UpdateEmployeeRequest.model_validate({"isActive": False, "reason": "Rời công ty"})

    response = employee_update_view.update_employee(
        employee_id,
        payload,
        request,
        AuthenticatedPrincipal(user_id=UUID("550e8400-e29b-41d4-a716-446655440009"), role="ADMIN"),
        db,
        "employee-update-002",
    )

    assert response.status_code == 409
    assert b"ASSIGNMENT:" in response.body
    db.commit.assert_not_called()


# AD53 phản ánh outbox đã lưu và không khẳng định worker đã thực thi.
def test_ai_instruction_execution_reports_outbox_without_worker_success(
    global_admin_client: TestClient,
    monkeypatch: pytest.MonkeyPatch,
) -> None:
    monkeypatch.setattr(
        instruction_execution_view,
        "query_one",
        lambda *_args, **_kwargs: {
            "instructionId": UUID("550e8400-e29b-41d4-a716-446655440004"),
            "executionStatus": "UNAVAILABLE",
            "workerExecutionStatus": "UNAVAILABLE",
            "outboxStatus": "ACKNOWLEDGED",
        },
    )

    response = global_admin_client.get(
        "/api/v1/admin/ai/instructions/550e8400-e29b-41d4-a716-446655440004/execution"
    )

    assert response.status_code == 200
    assert response.json()["data"]["outboxStatus"] == "ACKNOWLEDGED"
    assert response.json()["data"]["workerExecutionStatus"] == "UNAVAILABLE"


# Permission registry giữ SALES_MANAGER trong phạm vi hiện tại.
def test_admin_permission_registry_preserves_scope_boundaries(settings: Settings) -> None:
    assert "employees:read" in settings.constants.admin_global_permissions
    assert "audit:read" in settings.constants.admin_global_permissions
    assert "employees:read" not in settings.constants.admin_sales_manager_permissions
    assert "leads:read" in settings.constants.admin_sales_manager_permissions
    assert "lead-communications:summary-read" in settings.constants.admin_sales_manager_permissions
