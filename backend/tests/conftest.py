"""Shared test configuration and application fixtures."""

import os
from collections.abc import Iterator

import pytest
from fastapi import FastAPI
from fastapi.testclient import TestClient

os.environ.update(
    {
        "DATABASE_URL": "postgresql://test:test@127.0.0.1:1/metalift_test",
        "JWT_SECRET_KEY": "test-jwt-secret-" + ("a" * 48),
        "JWT_ISSUER": "metalift-test",
        "JWT_AUDIENCE": "metalift-test-client",
        "REFRESH_TOKEN_PEPPER": "test-refresh-pepper-" + ("b" * 48),
    }
)

from app.core.config import Settings
from app.main import create_app


# Cung cấp Settings hợp lệ, độc lập với file môi trường của máy kiểm thử.
@pytest.fixture
def settings() -> Settings:
    return Settings(
        _env_file=None,
        database_url="postgresql://test:test@127.0.0.1:1/metalift_test",
        jwt_secret_key="test-jwt-secret-" + ("a" * 48),
        jwt_issuer="metalift-test",
        jwt_audience="metalift-test-client",
        refresh_token_pepper="test-refresh-pepper-" + ("b" * 48),
    )


# Tạo ứng dụng FastAPI dùng Settings của fixture hiện tại.
@pytest.fixture
def app(settings: Settings) -> FastAPI:
    return create_app(settings)


# Mở TestClient và đảm bảo lifespan ứng dụng được khởi chạy trong kiểm thử.
@pytest.fixture
def client(app: FastAPI) -> Iterator[TestClient]:
    with TestClient(app) as test_client:
        yield test_client
