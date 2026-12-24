"""Kiểm thử contract API Guest và bảo vệ dữ liệu đăng ký OTP."""

import json
from uuid import UUID

import pytest
from cryptography.exceptions import InvalidTag
from cryptography.hazmat.primitives.ciphers.aead import AESGCM
from fastapi import FastAPI
from fastapi.testclient import TestClient
from pydantic import ValidationError

from app.core.config import Settings
from app.modules.guest.api_gu01_start_registration.models import StartRegistrationRequest
from app.modules.guest.api_gu02_verify_registration.models import VerifyRegistrationRequest
from app.modules.guest.registration import _purpose_key, encrypt_sms_payload, otp_digest


# Đảm bảo router công khai đủ 14 endpoint Guest theo đúng method và path contract.
def test_guest_router_contains_all_contract_endpoints(app: FastAPI) -> None:
    expected = {
        ("/api/v1/guest/registrations", "POST"),
        ("/api/v1/guest/registrations/{registrationId}/verification", "POST"),
        ("/api/v1/guest/registrations/{registrationId}/resend-code", "POST"),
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


# Yêu cầu đăng ký chuẩn hóa tên, kiểm tra E.164 và không biểu diễn password dạng rõ.
def test_registration_payload_validation_and_secret_redaction() -> None:
    password = "Example-Customer-Password-123!"
    payload = StartRegistrationRequest.model_validate(
        {"fullName": "  Khách thử nghiệm  ", "phone": "+84901234567", "password": password}
    )

    assert payload.fullName == "Khách thử nghiệm"
    assert payload.phone == "+84901234567"
    assert password not in repr(payload)
    with pytest.raises(ValidationError):
        StartRegistrationRequest.model_validate(
            {"fullName": "Khách", "phone": "0901234567", "password": password}
        )


# Từ chối OTP không đủ sáu chữ số ASCII trước khi truy vấn challenge.
def test_verification_payload_requires_six_ascii_digits() -> None:
    assert VerifyRegistrationRequest.model_validate({"code": "012345"}).code == "012345"
    with pytest.raises(ValidationError):
        VerifyRegistrationRequest.model_validate({"code": "12ab45"})


# Xác nhận HMAC phụ thuộc challenge và nội dung outbox chỉ đọc được bằng AES-GCM key.
def test_otp_is_challenge_bound_and_sms_outbox_payload_is_encrypted(settings: Settings) -> None:
    first_id = UUID("550e8400-e29b-41d4-a716-446655440010")
    second_id = UUID("550e8400-e29b-41d4-a716-446655440011")
    code = "038124"
    nonce, ciphertext = encrypt_sms_payload(
        challenge_id=first_id,
        phone="+84901234567",
        code=code,
        settings=settings,
    )
    key = _purpose_key(settings, b"registration-sms-outbox:v1")
    decoded = json.loads(AESGCM(key).decrypt(nonce, ciphertext, first_id.bytes))

    assert otp_digest(first_id, code, settings) != otp_digest(second_id, code, settings)
    assert decoded == {"code": code, "phone": "+84901234567"}
    with pytest.raises(InvalidTag):
        AESGCM(key).decrypt(nonce, ciphertext, second_id.bytes)


# Không cho anonymous caller đọc session Guest hoặc kích hoạt database query.
def test_customer_session_requires_access_token(client: TestClient) -> None:
    response = client.get("/api/v1/guest/session")

    assert response.status_code == 401
    assert response.json()["success"] is False
