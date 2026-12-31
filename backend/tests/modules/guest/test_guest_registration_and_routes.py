"""Kiểm tra các tuyến khách hàng sau khi chuyển sang cấp tài khoản qua Sale."""

from fastapi import FastAPI
from fastapi.testclient import TestClient


# Kiểm tra các tuyến khách hàng bao gồm đăng ký công khai chờ Admin duyệt.
def test_guest_router_contains_all_contract_endpoints(app: FastAPI) -> None:
    expected = {
        ("/api/v1/guest/registrations", "POST"),
        ("/api/v1/guest/projects/{project_id}/address", "GET"),
        ("/api/v1/guest/projects/{project_id}/address", "POST"),
        ("/api/v1/guest/projects/{project}/maintenance", "GET"),
        ("/api/v1/guest/projects/{project}/maintenance/{schedule_id}", "GET"),
        ("/api/v1/guest/projects/{project}/maintenance/{schedule_id}/feedback", "POST"),
        ("/api/v1/guest/session", "GET"),
        ("/api/v1/guest/projects", "GET"),
        ("/api/v1/guest/projects/{projectId}", "GET"),
        ("/api/v1/guest/projects/{projectId}/progress", "GET"),
        ("/api/v1/guest/projects/{projectId}/visit-schedules", "GET"),
        ("/api/v1/guest/projects/{projectId}/technician", "GET"),
        ("/api/v1/guest/projects/{projectId}/site-visits", "GET"),
        ("/api/v1/guest/projects/{projectId}/site-visits/{siteVisitId}", "GET"),
        ("/api/v1/guest/projects/{projectId}/site-visits/{siteVisitId}/feedback", "POST"),
        ("/api/v1/guest/notifications", "GET"),
        ("/api/v1/guest/notifications/{notificationId}/read", "POST"),
    }
    actual = {
        (path, method.upper())
        for path, path_item in app.openapi()["paths"].items()
        if path.startswith("/api/v1/guest")
        for method in path_item
        if method in {"get", "post"}
    }

    assert actual == expected


# Không cho anonymous caller đọc session Guest hoặc kích hoạt database query.
def test_customer_session_requires_access_token(client: TestClient) -> None:
    response = client.get("/api/v1/guest/session")

    assert response.status_code == 401
    assert response.json()["success"] is False
