"""Bảo mật OTP và idempotency cho các API đăng ký Customer."""

import hashlib
import hmac
import json
import secrets
from typing import Any
from uuid import UUID

from cryptography.hazmat.primitives.ciphers.aead import AESGCM
from fastapi.responses import JSONResponse
from sqlalchemy.orm import Session

from app.core.config import Settings
from app.core.database import execute_query, query_one
from app.core.responses import ApiResponse, error_response


# Tạo khóa có miền sử dụng riêng từ secret hiện có của backend.
def _purpose_key(settings: Settings, purpose: bytes) -> bytes:
    pepper = settings.refresh_token_pepper.get_secret_value().encode("utf-8")
    return hmac.new(pepper, b"metalift:guest:" + purpose, hashlib.sha256).digest()


# Tạo OTP ngẫu nhiên gồm đúng sáu chữ số ASCII.
def generate_otp() -> str:
    return f"{secrets.randbelow(1_000_000):06d}"


# Tạo digest có khóa gắn OTP với challenge cụ thể.
def otp_digest(challenge_id: UUID, code: str, settings: Settings) -> str:
    key = _purpose_key(settings, b"registration-code:v1")
    payload = challenge_id.bytes + b":" + code.encode("ascii")
    return hmac.new(key, payload, hashlib.sha256).hexdigest()


# Tạo hash số điện thoại để giới hạn gửi lại mà không lưu phone vào metadata outbox.
def phone_digest(phone: str, settings: Settings) -> str:
    key = _purpose_key(settings, b"registration-phone:v1")
    return hmac.new(key, phone.encode("ascii"), hashlib.sha256).hexdigest()


# Mã hóa payload SMS AES-GCM để outbox không lưu OTP dạng rõ.
def encrypt_sms_payload(
    *, challenge_id: UUID, phone: str, code: str, settings: Settings
) -> tuple[bytes, bytes]:
    key = _purpose_key(settings, b"registration-sms-outbox:v1")
    nonce = secrets.token_bytes(12)
    plaintext = json.dumps(
        {"phone": phone, "code": code}, sort_keys=True, separators=(",", ":")
    ).encode("utf-8")
    ciphertext = AESGCM(key).encrypt(nonce, plaintext, challenge_id.bytes)
    return nonce, ciphertext


# Tạo HMAC của command để không lưu password hoặc code trong idempotency.
def command_digest(operation: str, payload: Any, settings: Settings) -> str:
    key = _purpose_key(settings, b"registration-command:v1")
    encoded = json.dumps(
        {"operation": operation, "payload": payload},
        ensure_ascii=False,
        sort_keys=True,
        separators=(",", ":"),
    ).encode("utf-8")
    return hmac.new(key, encoded, hashlib.sha256).hexdigest()


# Tạo hash cho Idempotency-Key công khai thay vì lưu key gốc.
def idempotency_key_digest(operation: str, key_value: str, settings: Settings) -> str:
    key = _purpose_key(settings, b"registration-idempotency:v1")
    return hmac.new(
        key, operation.encode("utf-8") + b":" + key_value.encode("ascii"), hashlib.sha256
    ).hexdigest()


# Khóa command công khai, phát lại response hoặc từ chối payload khác.
def reserve_public_command(
    db: Session,
    *,
    operation: str,
    key_value: str,
    request_hash: str,
    settings: Settings,
) -> tuple[str | None, JSONResponse | None]:
    key_hash = idempotency_key_digest(operation, key_value, settings)
    execute_query(
        db,
        """DELETE FROM metalift.guest_registration_idempotency
           WHERE operation = :operation AND key_hash = :key_hash
             AND expires_at <= clock_timestamp()""",
        {"operation": operation, "key_hash": key_hash},
    )
    created = query_one(
        db,
        """INSERT INTO metalift.guest_registration_idempotency
           (operation, key_hash, request_hash, expires_at)
           VALUES (:operation, :key_hash, :request_hash,
                   clock_timestamp() + make_interval(hours => :ttl_hours))
           ON CONFLICT (operation, key_hash) DO NOTHING
           RETURNING key_hash""",
        {
            "operation": operation,
            "key_hash": key_hash,
            "request_hash": request_hash,
            "ttl_hours": settings.constants.idempotency_ttl_hours,
        },
    )
    if created is not None:
        return key_hash, None

    existing = query_one(
        db,
        """SELECT request_hash, response_status, response_body
           FROM metalift.guest_registration_idempotency
           WHERE operation = :operation AND key_hash = :key_hash FOR UPDATE""",
        {"operation": operation, "key_hash": key_hash},
    )
    if existing is None:
        raise RuntimeError("Không tìm thấy command idempotency vừa tranh chấp.")
    if not hmac.compare_digest(existing["request_hash"], request_hash):
        return None, error_response(
            status_code=409,
            business_code=settings.constants.idempotency_conflict,
            message="Idempotency-Key đã được dùng với request khác.",
            settings=settings,
        )
    if existing["response_body"] is None:
        return None, error_response(
            status_code=409,
            business_code=settings.constants.resource_state_conflict,
            message="Command đang được xử lý; hãy gửi lại cùng key và payload.",
            settings=settings,
        )
    body = existing["response_body"]
    if isinstance(body, str):
        body = json.loads(body)
    return None, JSONResponse(
        status_code=int(existing["response_status"]),
        content=body,
        headers={"Cache-Control": "no-store"},
    )


# Lưu status và envelope đầy đủ để command public có thể phát lại an toàn.
def complete_public_command(
    db: Session,
    *,
    operation: str,
    key_hash: str,
    request_hash: str,
    response: ApiResponse | JSONResponse,
    challenge_id: UUID | None = None,
) -> None:
    if isinstance(response, JSONResponse):
        status_code = response.status_code
        body: Any = json.loads(bytes(response.body))
    else:
        status_code = 200
        body = response
    result = query_one(
        db,
        """UPDATE metalift.guest_registration_idempotency
           SET challenge_id = :challenge_id, response_status = :response_status,
               response_body = CAST(:response_body AS JSONB)
           WHERE operation = :operation AND key_hash = :key_hash
             AND request_hash = :request_hash
           RETURNING key_hash""",
        {
            "challenge_id": challenge_id,
            "response_status": status_code,
            "response_body": json.dumps(body, ensure_ascii=False),
            "operation": operation,
            "key_hash": key_hash,
            "request_hash": request_hash,
        },
    )
    if result is None:
        raise RuntimeError("Không lưu được kết quả idempotency của Guest registration.")


# Che số điện thoại trong challenge response.
def mask_registration_phone(phone: str) -> str:
    if len(phone) <= 6:
        return "*" * len(phone)
    return f"{phone[:4]}{'*' * (len(phone) - 6)}{phone[-2:]}"
