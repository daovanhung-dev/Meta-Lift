"""View điều phối API gửi lại mã OTP đăng ký Customer."""

from typing import Annotated
from uuid import UUID

from fastapi import Depends, Header, Path, Request
from fastapi.responses import JSONResponse
from sqlalchemy.exc import InterfaceError, OperationalError
from sqlalchemy.orm import Session

from app.core.config import Settings
from app.core.database import execute_query, get_db, query_one
from app.core.responses import ApiResponse, error_response, success_response
from app.modules.admin.shared import _validate_idempotency_key
from app.modules.guest.api_gu03_resend_registration_code import query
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


# Ghi OTP mới vào outbox sau khi kiểm tra giới hạn theo challenge và số điện thoại.
def resend_registration_code(
    registration_id: Annotated[UUID, Path(alias="registrationId")],
    request: Request,
    db: Annotated[Session, Depends(get_db)],
    idempotency_key: Annotated[str | None, Header(alias="Idempotency-Key")] = None,
) -> ApiResponse | JSONResponse:
    settings: Settings = request.app.state.settings
    invalid_key = _validate_idempotency_key(idempotency_key, settings)
    if invalid_key is not None:
        db.rollback()
        return invalid_key

    operation = "guest.resend_registration_code"
    command = {"registrationId": str(registration_id)}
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
            raise RuntimeError("Không tạo được key hash cho gửi lại OTP.")

        challenge = query_one(
            db,
            query.SQL_LOCK_CHALLENGE,
            {
                "registration_id": registration_id,
                "resend_interval": settings.constants.guest_otp_resend_interval_seconds,
            },
        )
        if challenge is None:
            result = error_response(status_code=404, settings=settings)
        elif challenge["status"] != "PENDING_VERIFICATION" or not challenge["challengeValid"]:
            result = error_response(
                status_code=409,
                business_code=settings.constants.resource_state_conflict,
                message="Challenge đăng ký đã hết hạn hoặc không còn chờ xác minh.",
                settings=settings,
            )
            if challenge["status"] == "PENDING_VERIFICATION":
                execute_query(
                    db,
                    """UPDATE metalift.guest_registration_challenges
                       SET status = 'EXPIRED', updated_at = clock_timestamp()
                       WHERE id = :registration_id""",
                    {"registration_id": registration_id},
                )
        elif not challenge["resendAvailable"]:
            result = error_response(
                status_code=429,
                business_code=settings.constants.rate_limited,
                message="Chỉ có thể gửi lại OTP sau tối thiểu 60 giây.",
                settings=settings,
            )
        else:
            hashed_phone = phone_digest(challenge["phone"], settings)
            count_row = query_one(db, query.SQL_RESEND_COUNT, {"phone_hash": hashed_phone})
            resend_count = int(count_row["total"]) if count_row else 0
            if (
                resend_count >= settings.constants.guest_otp_max_resends_per_hour
                or challenge["resendCount"] >= settings.constants.guest_otp_max_resends_per_hour
            ):
                result = error_response(
                    status_code=429,
                    business_code=settings.constants.rate_limited,
                    message="Số lần gửi lại OTP trong một giờ đã đạt giới hạn.",
                    settings=settings,
                )
            else:
                code = generate_otp()
                updated = query_one(
                    db,
                    query.SQL_UPDATE_CHALLENGE,
                    {
                        "registration_id": registration_id,
                        "code_hash": otp_digest(registration_id, code, settings),
                        "code_ttl": settings.constants.guest_otp_ttl_seconds,
                        "resend_interval": settings.constants.guest_otp_resend_interval_seconds,
                        "max_resends": settings.constants.guest_otp_max_resends_per_hour,
                    },
                )
                if updated is None:
                    result = error_response(
                        status_code=429,
                        business_code=settings.constants.rate_limited,
                        message="Challenge không còn đủ điều kiện gửi lại OTP.",
                        settings=settings,
                    )
                else:
                    execute_query(
                        db,
                        query.SQL_SUPERSEDE_OLD_OUTBOX,
                        {"registration_id": registration_id},
                    )
                    nonce, ciphertext = encrypt_sms_payload(
                        challenge_id=registration_id,
                        phone=challenge["phone"],
                        code=code,
                        settings=settings,
                    )
                    outbox = query_one(
                        db,
                        query.SQL_CREATE_OUTBOX,
                        {
                            "challenge_id": registration_id,
                            "phone_hash": hashed_phone,
                            "payload_nonce": nonce,
                            "payload_ciphertext": ciphertext,
                        },
                    )
                    if outbox is None:
                        raise RuntimeError("Không ghi được OTP mới vào outbox.")
                    result = JSONResponse(
                        status_code=202,
                        content=success_response(
                            business_code=settings.constants.accepted,
                            message=(
                                "OTP mới đã được lưu vào outbox; SMS đang chờ cấu hình provider."
                            ),
                            data={
                                "registrationId": updated["registrationId"],
                                "phoneMasked": mask_phone(challenge["phone"]),
                                "status": updated["status"],
                                "codeExpiresAt": updated["codeExpiresAt"],
                                "resendAvailableAt": updated["resendAvailableAt"],
                            },
                            settings=settings,
                        ),
                        headers={"Cache-Control": "no-store"},
                    )
                    audit_guest_action(
                        db,
                        actor_id=registration_id,
                        actor_role="CUSTOMER_REGISTRATION",
                        action="GUEST_REGISTRATION_CODE_RESENT",
                        entity_type="GUEST_REGISTRATION",
                        entity_id=registration_id,
                    )

        complete_public_command(
            db,
            operation=operation,
            key_hash=key_hash,
            request_hash=request_hash,
            response=result,
            challenge_id=registration_id if challenge is not None else None,
        )
        db.commit()
        return result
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
