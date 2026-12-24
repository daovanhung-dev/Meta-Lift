"""View điều phối xác minh OTP và cấp thông tin Customer."""

import hmac
from typing import Annotated
from uuid import UUID

from fastapi import Depends, Header, Path, Request, Response
from fastapi.responses import JSONResponse
from sqlalchemy.exc import IntegrityError, InterfaceError, OperationalError
from sqlalchemy.orm import Session

from app.core.config import Settings
from app.core.database import execute_query, get_db, query_one
from app.core.responses import ApiResponse, error_response, success_response
from app.modules.admin.shared import _validate_idempotency_key
from app.modules.guest.api_gu02_verify_registration import query
from app.modules.guest.api_gu02_verify_registration.models import VerifyRegistrationRequest
from app.modules.guest.registration import (
    command_digest,
    complete_public_command,
    mask_registration_phone,
    otp_digest,
    reserve_public_command,
)
from app.modules.guest.shared import audit_guest_action


# Xác minh OTP, tạo hoặc khôi phục password CUSTOMER trong cùng transaction.
def verify_registration(
    registration_id: Annotated[UUID, Path(alias="registrationId")],
    payload: VerifyRegistrationRequest,
    request: Request,
    response: Response,
    db: Annotated[Session, Depends(get_db)],
    idempotency_key: Annotated[str | None, Header(alias="Idempotency-Key")] = None,
) -> ApiResponse | JSONResponse:
    settings: Settings = request.app.state.settings
    invalid_key = _validate_idempotency_key(idempotency_key, settings)
    if invalid_key is not None:
        db.rollback()
        return invalid_key

    operation = "guest.verify_registration"
    command = {"registrationId": str(registration_id), "code": payload.code}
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
            raise RuntimeError("Không tạo được key hash cho xác minh đăng ký.")

        challenge = query_one(db, query.SQL_LOCK_CHALLENGE, {"registration_id": registration_id})
        if challenge is None:
            result = error_response(status_code=404, settings=settings)
            complete_public_command(
                db,
                operation=operation,
                key_hash=key_hash,
                request_hash=request_hash,
                response=result,
            )
            db.commit()
            return result

        if challenge["status"] != "PENDING_VERIFICATION":
            result = error_response(
                status_code=409,
                business_code=settings.constants.resource_state_conflict,
                message="Challenge đã hết hạn, bị khóa hoặc đã xác minh.",
                settings=settings,
            )
            complete_public_command(
                db,
                operation=operation,
                key_hash=key_hash,
                request_hash=request_hash,
                response=result,
                challenge_id=registration_id,
            )
            db.commit()
            return result
        if not challenge["challengeValid"]:
            execute_query(db, query.SQL_EXPIRE_CHALLENGE, {"registration_id": registration_id})
            result = error_response(
                status_code=409,
                business_code=settings.constants.resource_state_conflict,
                message="Challenge đăng ký đã hết hạn.",
                settings=settings,
            )
            complete_public_command(
                db,
                operation=operation,
                key_hash=key_hash,
                request_hash=request_hash,
                response=result,
                challenge_id=registration_id,
            )
            db.commit()
            return result
        if not challenge["codeValid"]:
            result = error_response(
                status_code=409,
                business_code=settings.constants.resource_state_conflict,
                message="OTP đã hết hạn; hãy gửi lại mã trong thời gian challenge còn hiệu lực.",
                settings=settings,
            )
            complete_public_command(
                db,
                operation=operation,
                key_hash=key_hash,
                request_hash=request_hash,
                response=result,
                challenge_id=registration_id,
            )
            db.commit()
            return result

        expected_hash = otp_digest(registration_id, payload.code, settings)
        if not hmac.compare_digest(challenge["codeHash"], expected_hash):
            attempt = query_one(
                db,
                query.SQL_INCREMENT_ATTEMPT,
                {
                    "registration_id": registration_id,
                    "max_attempts": settings.constants.guest_otp_max_attempts,
                },
            )
            locked = attempt is None or attempt["status"] == "LOCKED"
            result = error_response(
                status_code=409 if locked else 401,
                business_code=(
                    settings.constants.resource_state_conflict
                    if locked
                    else settings.constants.invalid_credentials
                ),
                message=(
                    "Challenge đã bị khóa do nhập sai OTP quá số lần cho phép."
                    if locked
                    else "OTP không hợp lệ."
                ),
                settings=settings,
            )
            complete_public_command(
                db,
                operation=operation,
                key_hash=key_hash,
                request_hash=request_hash,
                response=result,
                challenge_id=registration_id,
            )
            db.commit()
            return result

        account = query_one(db, query.SQL_ACCOUNT, {"phone": challenge["phone"]})
        if account is not None and account["role"] != "CUSTOMER":
            execute_query(db, query.SQL_VERIFY_CHALLENGE, {"registration_id": registration_id})
            result = error_response(
                status_code=409,
                business_code=settings.constants.resource_conflict,
                message="Số điện thoại đã thuộc tài khoản khác; role hiện tại không bị thay đổi.",
                settings=settings,
            )
            audit_guest_action(
                db,
                actor_id=registration_id,
                actor_role="CUSTOMER_REGISTRATION",
                action="GUEST_REGISTRATION_ROLE_CONFLICT",
                entity_type="GUEST_REGISTRATION",
                entity_id=registration_id,
            )
            complete_public_command(
                db,
                operation=operation,
                key_hash=key_hash,
                request_hash=request_hash,
                response=result,
                challenge_id=registration_id,
            )
            db.commit()
            return result

        if account is not None and not account["isActive"]:
            execute_query(db, query.SQL_VERIFY_CHALLENGE, {"registration_id": registration_id})
            result = error_response(
                status_code=409,
                business_code=settings.constants.resource_state_conflict,
                message="Tài khoản Customer đang bị vô hiệu hóa.",
                settings=settings,
            )
            complete_public_command(
                db,
                operation=operation,
                key_hash=key_hash,
                request_hash=request_hash,
                response=result,
                challenge_id=registration_id,
            )
            db.commit()
            return result

        if account is None:
            customer = query_one(
                db,
                query.SQL_CREATE_CUSTOMER,
                {
                    "display_name": challenge["fullName"],
                    "phone": challenge["phone"],
                    "password_hash": challenge["passwordHash"],
                },
            )
            account_created = True
            audit_action = "GUEST_CUSTOMER_CREATED"
        else:
            customer = query_one(
                db,
                query.SQL_UPDATE_CUSTOMER_PASSWORD,
                {"account_id": account["id"], "password_hash": challenge["passwordHash"]},
            )
            account_created = False
            audit_action = "GUEST_CUSTOMER_PASSWORD_RESET"
        if customer is None:
            raise RuntimeError("Không tạo hoặc cập nhật được tài khoản Customer.")
        verified = query_one(
            db,
            query.SQL_VERIFY_CHALLENGE,
            {"registration_id": registration_id},
        )
        if verified is None:
            raise RuntimeError("Challenge không chuyển sang VERIFIED được.")

        data = {
            "customerAccountId": customer["id"],
            "role": customer["role"],
            "displayName": customer["displayName"],
            "phoneMasked": mask_registration_phone(challenge["phone"]),
            "phoneVerifiedAt": customer["phoneVerifiedAt"],
            "accountCreated": account_created,
        }
        body = success_response(
            business_code=(
                settings.constants.created if account_created else settings.constants.success
            ),
            message=(
                "Tài khoản Customer đã được xác minh."
                if account_created
                else "Tài khoản Customer đã được xác minh và password được cập nhật."
            ),
            data=data,
            settings=settings,
        )
        result = JSONResponse(
            status_code=201 if account_created else 200,
            content=body,
            headers={"Cache-Control": "no-store"},
        )
        response.status_code = result.status_code
        audit_guest_action(
            db,
            actor_id=customer["id"],
            actor_role="CUSTOMER",
            action=audit_action,
            entity_type="USER_ACCOUNT",
            entity_id=customer["id"],
        )
        complete_public_command(
            db,
            operation=operation,
            key_hash=key_hash,
            request_hash=request_hash,
            response=result,
            challenge_id=registration_id,
        )
        db.commit()
        return result
    except IntegrityError:
        db.rollback()
        return error_response(
            status_code=409,
            business_code=settings.constants.resource_conflict,
            message="Số điện thoại đã được đăng ký hoặc có challenge đang hoạt động.",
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
