"""View điều phối API bắt đầu đăng ký Customer."""

from typing import Annotated
from uuid import uuid4

from fastapi import Depends, Header, Request
from fastapi.responses import JSONResponse
from sqlalchemy.exc import IntegrityError, InterfaceError, OperationalError
from sqlalchemy.orm import Session

from app.core.config import Settings
from app.core.database import execute_query, get_db, query_one
from app.core.responses import ApiResponse, error_response, success_response
from app.core.security.password import hash_password
from app.modules.admin.shared import _validate_idempotency_key
from app.modules.guest.api_gu01_start_registration import query
from app.modules.guest.api_gu01_start_registration.models import StartRegistrationRequest
from app.modules.guest.registration import (
    command_digest,
    complete_public_command,
    encrypt_sms_payload,
    generate_otp,
    otp_digest,
    phone_digest,
    reserve_public_command,
)
from app.modules.guest.shared import audit_guest_action, mask_phone


# Tạo challenge đăng ký và SMS outbox nhưng không gửi OTP tới provider bên ngoài.
def start_registration(
    payload: StartRegistrationRequest,
    request: Request,
    db: Annotated[Session, Depends(get_db)],
    idempotency_key: Annotated[str | None, Header(alias="Idempotency-Key")] = None,
) -> ApiResponse | JSONResponse:
    settings: Settings = request.app.state.settings
    invalid_key = _validate_idempotency_key(idempotency_key, settings)
    if invalid_key is not None:
        db.rollback()
        return invalid_key

    operation = "guest.start_registration"
    command = {
        "fullName": payload.fullName,
        "phone": payload.phone,
        "password": payload.password.get_secret_value(),
    }
    request_hash = command_digest(operation, command, settings)
    try:
        key_hash, replay = reserve_public_command(
            db,
            operation=operation,
            key_value=idempotency_key or "",
            request_hash=request_hash,
            settings=settings,
        )
        if replay is not None:
            db.rollback()
            return replay
        if key_hash is None:
            raise RuntimeError("Không tạo được key hash cho đăng ký.")

        execute_query(db, query.SQL_EXPIRE_ACTIVE, {"phone": payload.phone})
        active = query_one(db, query.SQL_ACTIVE_CHALLENGE, {"phone": payload.phone})
        if active is not None:
            response = error_response(
                status_code=409,
                business_code=settings.constants.resource_state_conflict,
                message="Số điện thoại đang có challenge đăng ký còn hiệu lực.",
                settings=settings,
            )
            complete_public_command(
                db,
                operation=operation,
                key_hash=key_hash,
                request_hash=request_hash,
                response=response,
                challenge_id=active["id"],
            )
            db.commit()
            return response

        challenge_id = uuid4()
        code = generate_otp()
        challenge = query_one(
            db,
            query.SQL_CREATE_CHALLENGE,
            {
                "id": challenge_id,
                "full_name": payload.fullName,
                "phone": payload.phone,
                "password_hash": hash_password(payload.password.get_secret_value()),
                "code_hash": otp_digest(challenge_id, code, settings),
                "code_ttl": settings.constants.guest_otp_ttl_seconds,
                "challenge_ttl": settings.constants.guest_registration_ttl_seconds,
                "resend_interval": settings.constants.guest_otp_resend_interval_seconds,
            },
        )
        if challenge is None:
            raise RuntimeError("Không tạo được challenge đăng ký.")
        nonce, ciphertext = encrypt_sms_payload(
            challenge_id=challenge_id,
            phone=payload.phone,
            code=code,
            settings=settings,
        )
        outbox = query_one(
            db,
            query.SQL_CREATE_OUTBOX,
            {
                "challenge_id": challenge_id,
                "phone_hash": phone_digest(payload.phone, settings),
                "payload_nonce": nonce,
                "payload_ciphertext": ciphertext,
            },
        )
        if outbox is None:
            raise RuntimeError("Không ghi được OTP vào outbox.")

        data = {
            "registrationId": challenge["registrationId"],
            "phoneMasked": mask_phone(payload.phone),
            "status": challenge["status"],
            "codeExpiresAt": challenge["codeExpiresAt"],
            "resendAvailableAt": challenge["resendAvailableAt"],
        }
        body = success_response(
            business_code=settings.constants.accepted,
            message="Challenge đăng ký đã được lưu; SMS đang chờ cấu hình provider.",
            data=data,
            settings=settings,
        )
        response = JSONResponse(
            status_code=202,
            content=body,
            headers={"Cache-Control": "no-store"},
        )
        audit_guest_action(
            db,
            actor_id=challenge_id,
            actor_role="CUSTOMER_REGISTRATION",
            action="GUEST_REGISTRATION_STARTED",
            entity_type="GUEST_REGISTRATION",
            entity_id=challenge_id,
        )
        complete_public_command(
            db,
            operation=operation,
            key_hash=key_hash,
            request_hash=request_hash,
            response=response,
            challenge_id=challenge_id,
        )
        db.commit()
        return response
    except IntegrityError:
        db.rollback()
        return error_response(
            status_code=409,
            business_code=settings.constants.resource_state_conflict,
            message="Số điện thoại đang có challenge đăng ký còn hiệu lực.",
            settings=settings,
        )
    except (InterfaceError, OperationalError):
        db.rollback()
        return error_response(
            status_code=503,
            business_code=settings.constants.system_unavailable,
            message="Hệ thống tạm thời chưa sẵn sàng.",
            settings=settings,
        )
    except Exception:
        db.rollback()
        raise
