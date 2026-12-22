"""Kiểm tra hợp đồng HTTP của API đăng nhập."""

import pytest
from fastapi.testclient import TestClient

from app.modules.auth.api_au01_login.validate import normalize_identifier


# Kiểm tra các định dạng định danh được app chấp nhận.
@pytest.mark.parametrize(
    ("identifier", "expected"),
    [("  ADMIN  ", "admin"), ("0901234567", "+84901234567"), ("+84901234567", "+84901234567")],
)
def test_normalize_identifier(identifier: str, expected: str) -> None:
    assert normalize_identifier(identifier) == expected


# Kiểm tra request thiếu trường và định danh sai được trả theo envelope.
def test_login_validation(client: TestClient) -> None:
    missing = client.post("/api/v1/auth/login", json={"identifier": "admin"})
    invalid = client.post("/api/v1/auth/login", json={"identifier": "!!!", "password": "hidden"})
    malformed = client.post(
        "/api/v1/auth/login", content="{", headers={"Content-Type": "application/json"}
    )
    assert (missing.status_code, missing.json()["businessCode"]) == (422, "ML-REQ-002")
    assert (invalid.status_code, invalid.json()["businessCode"]) == (422, "ML-REQ-003")
    assert (malformed.status_code, malformed.json()["businessCode"]) == (400, "ML-REQ-001")
    assert "hidden" not in invalid.text


# Kiểm tra lỗi database được trả về an toàn và không lộ mật khẩu.
def test_login_database_unavailable(client: TestClient) -> None:
    response = client.post(
        "/api/v1/auth/login", json={"identifier": "admin", "password": "secret-marker"}
    )
    assert response.status_code == 503
    assert response.json()["businessCode"] == "ML-SYS-002"
    assert response.json()["data"] is None
    assert "secret-marker" not in response.text
