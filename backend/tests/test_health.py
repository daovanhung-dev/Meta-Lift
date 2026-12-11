"""HTTP health and exception contract tests."""

from typing import Any

from fastapi import FastAPI
from fastapi.testclient import TestClient
from sqlalchemy.exc import OperationalError

from app.core.database import get_db


class _Result:
    def scalar_one(self) -> int:
        return 1


class _Session:
    def __init__(self, error: Exception | None = None) -> None:
        self.error = error

    def execute(self, statement: Any, params: Any = None) -> _Result:
        del statement, params
        if self.error is not None:
            raise self.error
        return _Result()


def test_liveness_uses_envelope_and_propagates_trace_id(client: TestClient) -> None:
    response = client.get("/health/live", headers={"X-Trace-Id": "client-trace-17"})

    assert response.status_code == 200
    body = response.json()
    assert body["success"] is True
    assert body["businessCode"] == "ML-COM-000"
    assert body["data"] == {"status": "live"}
    assert body["errors"] == []
    assert body["traceId"] == "client-trace-17"
    assert response.headers["X-Trace-Id"] == "client-trace-17"


def test_liveness_replaces_unsafe_trace_id(client: TestClient) -> None:
    response = client.get("/health/live", headers={"X-Trace-Id": "has spaces"})

    assert response.status_code == 200
    assert response.json()["traceId"] != "has spaces"
    assert response.headers["X-Trace-Id"] == response.json()["traceId"]


def test_readiness_returns_success_when_database_query_succeeds(
    app: FastAPI,
    client: TestClient,
) -> None:
    app.dependency_overrides[get_db] = lambda: _Session()
    response = client.get("/health/ready")

    assert response.status_code == 200
    assert response.json()["businessCode"] == "ML-COM-000"
    assert response.json()["data"] == {"status": "ready"}


def test_readiness_returns_safe_503_when_database_is_unavailable(
    app: FastAPI,
    client: TestClient,
) -> None:
    secret_marker = "db-password-must-not-leak"
    error = OperationalError("SELECT 1", {}, RuntimeError(secret_marker))
    app.dependency_overrides[get_db] = lambda: _Session(error)

    response = client.get("/health/ready")

    assert response.status_code == 503
    assert response.json()["businessCode"] == "ML-SYS-002"
    assert response.json()["data"] is None
    assert secret_marker not in response.text


def test_framework_404_and_405_errors_use_shared_envelope(client: TestClient) -> None:
    missing = client.get("/does-not-exist")
    wrong_method = client.post("/health/live")

    assert missing.status_code == 404
    assert missing.json()["businessCode"] == "ML-RESOURCE-001"
    assert "errors" in missing.json()
    assert wrong_method.status_code == 405
    assert wrong_method.json()["businessCode"] == "ML-REQ-010"
    assert wrong_method.headers.get("allow")
