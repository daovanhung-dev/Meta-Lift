"""Kiểm tra tạo account nhân viên qua Admin API."""

from collections.abc import Iterator
from datetime import UTC, datetime
from unittest.mock import Mock
from uuid import UUID, uuid4

import pytest
from fastapi import FastAPI
from fastapi.testclient import TestClient
from sqlalchemy.exc import IntegrityError

from app.core.database import get_db
from app.core.security.access_token import create_access_token
from app.core.security.authorization import AuthenticatedPrincipal, get_active_admin
from app.core.security.password import verify_password
from app.modules.admin.api_ad01_create_employee import query
from app.modules.auth.api_au01_login.validate import normalize_identifier


# Cung cấp client Admin và database double để kiểm tra route không cần PostgreSQL.
@pytest.fixture
def admin_client(
    app: FastAPI,
    monkeypatch: pytest.MonkeyPatch,
) -> Iterator[tuple[TestClient, dict[str, object]]]:
    actor_id = UUID("550e8400-e29b-41d4-a716-446655440001")
    employee_id = UUID("550e8400-e29b-41d4-a716-446655440002")
    db = Mock()
    audit_events: list[UUID] = []
    inserted: list[dict[str, object]] = []
    records: dict[str, dict[str, object]] = {}
    app.dependency_overrides[get_db] = lambda: db
    app.dependency_overrides[get_active_admin] = lambda: AuthenticatedPrincipal(
        user_id=actor_id,
        role="ADMIN",
    )

    # Dựng idempotency state giả để lặp request qua cùng client.
    def reserve(
        _db: object,
        *,
        idempotency_key: str,
        request_hash: str,
        **_kwargs: object,
    ) -> dict[str, object]:
        current = records.get(idempotency_key)
        if current is not None:
            return {
                "is_new": False,
                "request_hash": current["request_hash"],
                "response_status": current["response_status"],
                "response_data": current["response_data"],
            }
        current = {
            "is_new": True,
            "request_hash": request_hash,
            "response_status": None,
            "response_data": None,
        }
        records[idempotency_key] = current
        return current

    # Giữ dữ liệu đã băm để test rằng request password không được lưu rõ.
    def insert_employee(
        _db: object,
        **values: object,
    ) -> dict[str, object]:
        inserted.append(values)
        return {
            "id": employee_id,
            "display_name": values["display_name"],
            "role": values["role"],
            "username": values["username"],
            "phone": values["phone"],
            "is_active": True,
            "created_at": datetime(2026, 12, 24, 2, 30, tzinfo=UTC),
        }

    # Đếm audit event để xác nhận replay không ghi thêm event.
    def insert_audit_event(_db: object, *, entity_id: UUID, **_kwargs: object) -> None:
        audit_events.append(entity_id)

    # Giữ response data an toàn cho lần gửi lại cùng command.
    def complete_idempotency(
        _db: object,
        *,
        idempotency_key: str,
        request_hash: str,
        response_status: int,
        response_data: dict[str, object],
        **_kwargs: object,
    ) -> None:
        records[idempotency_key].update(
            {
                "request_hash": request_hash,
                "response_status": response_status,
                "response_data": response_data,
            }
        )

    monkeypatch.setattr(query, "reserve_idempotency", reserve)
    monkeypatch.setattr(query, "insert_employee", insert_employee)
    monkeypatch.setattr(query, "insert_audit_event", insert_audit_event)
    monkeypatch.setattr(query, "complete_idempotency", complete_idempotency)
    state: dict[str, object] = {
        "actor_id": actor_id,
        "audit_events": audit_events,
        "db": db,
        "employee_id": employee_id,
        "inserted": inserted,
        "records": records,
    }
    with TestClient(app) as test_client:
        yield test_client, state
    app.dependency_overrides.clear()


# Xác nhận helper đăng nhập chuẩn hóa username và số điện thoại như account API.
def test_employee_request_uses_login_identifier_rules() -> None:
    assert normalize_identifier("  Minh.Tuan  ") == "minh.tuan"
    assert normalize_identifier("0901234567") == "+84901234567"


# Tạo account SALE/TECHNICIAN, băm mật khẩu, audit và cache response.
def test_create_employee_returns_safe_created_resource(
    admin_client: tuple[TestClient, dict[str, object]],
) -> None:
    client, state = admin_client
    response = client.post(
        "/api/v1/admin/employees",
        headers={"Idempotency-Key": "employee-create-001"},
        json={
            "displayName": " Nguyễn Hoàng Nam ",
            "role": "TECHNICIAN",
            "username": "Hoang.Nam",
            "phone": "0901234567",
            "password": "initial-password-12",
        },
    )

    assert response.status_code == 201
    assert response.json()["businessCode"] == "ML-COM-001"
    assert response.json()["data"]["role"] == "TECHNICIAN"
    assert response.json()["data"]["displayName"] == "Nguyễn Hoàng Nam"
    assert response.json()["data"]["username"] == "hoang.nam"
    assert response.json()["data"]["phone"] == "+84901234567"
    assert response.json()["data"]["isActive"] is True
    assert response.headers["cache-control"] == "no-store"
    assert "initial-password-12" not in response.text
    inserted = state["inserted"]
    assert isinstance(inserted, list) and len(inserted) == 1
    password_hash = inserted[0]["password_hash"]
    assert isinstance(password_hash, str)
    assert password_hash.startswith("$argon2id$")
    assert verify_password("initial-password-12", password_hash)
    assert state["audit_events"] == [state["employee_id"]]


# Gửi lại cùng key và payload trả cùng account, không tạo bản ghi hoặc audit thứ hai.
def test_same_idempotency_key_replays_created_employee(
    admin_client: tuple[TestClient, dict[str, object]],
) -> None:
    client, state = admin_client
    headers = {"Idempotency-Key": "employee-create-replay"}
    payload = {
        "displayName": "Nguyễn Hoàng Nam",
        "role": "TECHNICIAN",
        "username": "hoang.nam",
        "password": "initial-password-12",
    }

    first = client.post("/api/v1/admin/employees", headers=headers, json=payload)
    second = client.post("/api/v1/admin/employees", headers=headers, json=payload)

    assert first.status_code == second.status_code == 201
    assert first.json()["data"] == second.json()["data"]
    assert second.headers["cache-control"] == "no-store"
    assert len(state["inserted"]) == 1
    assert len(state["audit_events"]) == 1


# Trả conflict khi PostgreSQL báo username hoặc phone đã tồn tại.
def test_duplicate_employee_identifier_returns_resource_conflict(
    admin_client: tuple[TestClient, dict[str, object]],
    monkeypatch: pytest.MonkeyPatch,
) -> None:
    client, state = admin_client
    diagnostics = Mock()
    diagnostics.constraint_name = "ux_user_accounts_username"
    database_error = IntegrityError("INSERT employee", {}, Mock(diag=diagnostics))
    monkeypatch.setattr(query, "insert_employee", Mock(side_effect=database_error))

    response = client.post(
        "/api/v1/admin/employees",
        headers={"Idempotency-Key": "employee-duplicate-identifier"},
        json={
            "displayName": "Nguyen An",
            "role": "SALE",
            "username": "nguyen.an",
            "password": "initial-password-12",
        },
    )

    assert response.status_code == 409
    assert response.json()["businessCode"] == "ML-RESOURCE-002"
    assert response.headers["cache-control"] == "no-store"
    assert state["audit_events"] == []


# Từ chối tái dùng key với payload khác mà không tạo account mới.
def test_idempotency_key_with_different_payload_conflicts(
    admin_client: tuple[TestClient, dict[str, object]],
) -> None:
    client, state = admin_client
    headers = {"Idempotency-Key": "employee-create-conflict"}
    first = client.post(
        "/api/v1/admin/employees",
        headers=headers,
        json={
            "displayName": "Nguyễn Hoàng Nam",
            "role": "TECHNICIAN",
            "username": "hoang.nam",
            "password": "initial-password-12",
        },
    )
    second = client.post(
        "/api/v1/admin/employees",
        headers=headers,
        json={
            "displayName": "Trần Minh Tuấn",
            "role": "SALE",
            "username": "minh.tuan",
            "password": "another-password-12",
        },
    )

    assert first.status_code == 201
    assert second.status_code == 409
    assert second.json()["businessCode"] == "ML-REQ-007"
    assert len(state["inserted"]) == 1
    assert len(state["audit_events"]) == 1


# Từ chối request chưa có định danh, role ngoài phạm vi hoặc mật khẩu yếu.
@pytest.mark.parametrize(
    "overrides",
    [
        (
            {
                "username": None,
                "phone": None,
            }
        ),
        (
            {
                "displayName": "Nguyen An",
                "role": "CUSTOMER",
                "username": "nguyen.an",
                "password": "initial-password-12",
            }
        ),
        (
            {
                "displayName": "Nguyen An",
                "role": "SALE",
                "username": "nguyen.an",
                "password": "short",
            }
        ),
    ],
)
def test_create_employee_validates_request(
    admin_client: tuple[TestClient, dict[str, object]],
    overrides: dict[str, object],
) -> None:
    client, state = admin_client
    payload: dict[str, object] = {
        "displayName": "Nguyen An",
        "role": "SALE",
        "username": "nguyen.an",
        "password": "initial-password-12",
    }
    payload.update(overrides)
    response = client.post(
        "/api/v1/admin/employees",
        headers={"Idempotency-Key": "employee-create-invalid"},
        json=payload,
    )

    assert response.status_code == 422
    assert response.json()["success"] is False
    assert len(state["inserted"]) == 0


# Trả lỗi chuẩn khi thiếu Idempotency-Key trên command tạo account.
def test_create_employee_requires_idempotency_key(
    admin_client: tuple[TestClient, dict[str, object]],
) -> None:
    client, state = admin_client
    response = client.post(
        "/api/v1/admin/employees",
        json={
            "displayName": "Nguyen An",
            "role": "SALE",
            "username": "nguyen.an",
            "password": "initial-password-12",
        },
    )

    assert response.status_code == 400
    assert response.json()["businessCode"] == "ML-REQ-009"
    assert len(state["inserted"]) == 0


# Dùng token đã ký để kiểm tra thiếu quyền và account Admin bị vô hiệu hóa.
def test_admin_authorization_requires_active_admin_account(
    client: TestClient,
    settings: object,
    monkeypatch: pytest.MonkeyPatch,
) -> None:
    from app.core.security import authorization

    admin_settings = settings
    actor_id = uuid4()
    sale_token = create_access_token(
        {"sub": str(actor_id), "role": "SALE", "jti": "sale-token"},
        settings=admin_settings,
    )
    sale_response = client.post(
        "/api/v1/admin/employees",
        headers={
            "Authorization": f"Bearer {sale_token}",
            "Idempotency-Key": "employee-create-sale",
        },
        json={
            "displayName": "Nguyen An",
            "role": "SALE",
            "username": "nguyen.an",
            "password": "initial-password-12",
        },
    )
    assert sale_response.status_code == 403
    assert sale_response.json()["businessCode"] == "ML-AUTH-004"

    admin_token = create_access_token(
        {"sub": str(actor_id), "role": "ADMIN", "jti": "admin-token"},
        settings=admin_settings,
    )

    # Mô phỏng account bị tắt sau khi access token được phát hành.
    def inactive_admin(_db: object, _sql: str, _params: object) -> dict[str, object]:
        return {"id": actor_id, "role": "ADMIN", "is_active": False}

    monkeypatch.setattr(authorization, "query_one", inactive_admin)
    inactive_response = client.post(
        "/api/v1/admin/employees",
        headers={
            "Authorization": f"Bearer {admin_token}",
            "Idempotency-Key": "employee-create-inactive-admin",
        },
        json={
            "displayName": "Nguyen An",
            "role": "SALE",
            "username": "nguyen.an",
            "password": "initial-password-12",
        },
    )

    assert inactive_response.status_code == 401
    assert inactive_response.json()["businessCode"] == "ML-AUTH-003"
