"""Kiểm thử cookie phiên trình duyệt và ranh giới cùng origin."""

from collections.abc import Iterator
from unittest.mock import Mock
from uuid import uuid4

import pytest
from fastapi import FastAPI
from fastapi.testclient import TestClient

from app.core.config import Settings
from app.core.database import get_db
from app.core.responses import success_response
from app.modules.auth.api_au05_web_login import view as web_login
from app.modules.auth.api_au06_web_refresh import view as web_refresh
from app.modules.auth.api_au07_web_logout import view as web_logout


# Cung cấp client với session giả để kiểm tra route Web không kết nối database thật.
@pytest.fixture
def web_auth_client(app: FastAPI) -> Iterator[TestClient]:
    app.dependency_overrides[get_db] = lambda: Mock()
    with TestClient(app) as test_client:
        yield test_client
    app.dependency_overrides.clear()


# Kiểm tra access token được trả về nhưng refresh token chỉ nằm trong cookie HttpOnly.
@pytest.mark.parametrize("remember_login", [True, False])
def test_web_login_sets_cookie_with_requested_lifetime(
    web_auth_client: TestClient,
    settings: Settings,
    monkeypatch: pytest.MonkeyPatch,
    remember_login: bool,
) -> None:
    monkeypatch.setattr(
        web_login,
        "login",
        lambda *_args: success_response(
            data={
                "accessToken": "access-marker",
                "refreshToken": "refresh-marker",
                "expiresIn": 900,
                "refreshExpiresIn": 2_592_000,
                "user": {
                    "id": "user-1",
                    "displayName": "Nguyễn An",
                    "role": "ADMIN",
                },
            },
            settings=settings,
        ),
    )

    response = web_auth_client.post(
        "/api/v1/auth/web/login",
        headers={"Origin": "http://testserver"},
        json={
            "identifier": "admin",
            "password": "password-marker",
            "rememberLogin": remember_login,
        },
    )

    assert response.status_code == 200
    assert response.json()["data"]["accessToken"] == "access-marker"
    assert "refreshToken" not in response.json()["data"]
    assert "refresh-marker" not in response.text
    cookies = response.headers.get_list("set-cookie")
    assert len(cookies) == 2
    assert all("Secure" in cookie and "HttpOnly" in cookie for cookie in cookies)
    assert all("SameSite=strict" in cookie for cookie in cookies)
    assert all("Path=/api/v1/auth/web" in cookie for cookie in cookies)
    assert all(("Max-Age=2592000" in cookie) == remember_login for cookie in cookies)


# Từ chối request không cùng origin trước khi gọi xác thực tài khoản.
def test_web_login_rejects_cross_origin_request(
    web_auth_client: TestClient,
    monkeypatch: pytest.MonkeyPatch,
) -> None:
    monkeypatch.setattr(
        web_login,
        "login",
        lambda *_args: pytest.fail("login must not run for a foreign origin"),
    )

    response = web_auth_client.post(
        "/api/v1/auth/web/login",
        headers={"Origin": "https://attacker.example"},
        json={"identifier": "admin", "password": "secret"},
    )

    assert response.status_code == 403
    assert response.json()["businessCode"] == "ML-AUTH-004"
    assert response.headers["cache-control"] == "no-store"


# Xác nhận refresh xoay token trong cookie và không tiết lộ token mới qua JSON.
def test_web_refresh_rotates_cookie_without_returning_refresh_token(
    web_auth_client: TestClient,
    settings: Settings,
    monkeypatch: pytest.MonkeyPatch,
) -> None:
    monkeypatch.setattr(
        web_refresh,
        "refresh_tokens",
        lambda *_args: success_response(
            data={
                "accessToken": "next-access",
                "refreshToken": "next-refresh-marker",
                "expiresIn": 900,
                "refreshExpiresIn": 2_592_000,
            },
            settings=settings,
        ),
    )

    response = web_auth_client.post(
        "/api/v1/auth/web/refresh",
        headers={
            "Origin": "http://testserver",
            "Cookie": (
                f"{settings.constants.web_refresh_cookie_name}=current-refresh; "
                f"{settings.constants.web_remember_cookie_name}=1"
            ),
        },
    )

    assert response.status_code == 200
    assert response.json()["data"]["accessToken"] == "next-access"
    assert "refreshToken" not in response.json()["data"]
    assert "next-refresh-marker" not in response.text
    assert any(
        "next-refresh-marker" in cookie for cookie in response.headers.get_list("set-cookie")
    )
    assert all("Max-Age=2592000" in cookie for cookie in response.headers.get_list("set-cookie"))


# Đảm bảo logout thu hồi PostgreSQL session và hết hạn cả hai cookie Web.
def test_web_logout_revokes_session_and_clears_cookies(
    web_auth_client: TestClient,
    settings: Settings,
    monkeypatch: pytest.MonkeyPatch,
) -> None:
    db = Mock()
    monkeypatch.setattr(web_logout, "query_one", lambda *_args: {"session_id": uuid4()})
    monkeypatch.setattr(web_logout, "execute_query", lambda *_args: None)
    web_auth_client.app.dependency_overrides[get_db] = lambda: db

    response = web_auth_client.post(
        "/api/v1/auth/web/logout",
        headers={
            "Origin": "http://testserver",
            "Cookie": f"{settings.constants.web_refresh_cookie_name}=current-refresh",
        },
    )

    assert response.status_code == 200
    assert response.json()["data"]["loggedOut"] is True
    assert db.commit.call_count == 1
    assert len(response.headers.get_list("set-cookie")) == 2
    assert all("Max-Age=0" in cookie for cookie in response.headers.get_list("set-cookie"))
