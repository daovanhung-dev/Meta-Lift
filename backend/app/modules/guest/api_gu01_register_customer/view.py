"""View điều phối API khách hàng tự đăng ký tài khoản chờ Admin duyệt."""

import hashlib
from typing import Annotated

from fastapi import Depends, Request, Response
from fastapi.responses import JSONResponse
from sqlalchemy.exc import IntegrityError
from sqlalchemy.orm import Session

from app.core.database import execute_query, get_db, query_many, query_one
from app.core.responses import ApiResponse, error_response, success_response
from app.core.security.password import hash_password
from app.modules.auth.api_au01_login import query as login_query
from app.modules.guest.api_gu01_register_customer import query
from app.modules.guest.api_gu01_register_customer.models import CustomerRegistrationRequest


# Tiếp nhận yêu cầu tự đăng ký từ khách hàng và gửi thông báo cho Admin toàn hệ thống.
def register_customer(
    payload: CustomerRegistrationRequest,
    request: Request,
    response: Response,
    db: Annotated[Session, Depends(get_db)],
) -> ApiResponse | JSONResponse:
    settings = request.app.state.settings
    constants = settings.constants
    response.headers["Cache-Control"] = "no-store"
    client_ip = request.headers.get(
        "x-real-ip", request.client.host if request.client else "unknown"
    )
    ip_bucket = "reg-ip:" + hashlib.sha256(client_ip.encode()).hexdigest()
    phone_bucket = "reg-phone:" + hashlib.sha256(payload.phone.encode()).hexdigest()
    for bucket in (ip_bucket, phone_bucket):
        attempt = (
            execute_query(
                db,
                login_query.LOCK_ATTEMPT,
                {"bucket": bucket, "window_seconds": constants.login_window_seconds},
            )
            .mappings()
            .one()
        )
        if attempt["failures"] >= constants.login_attempt_limit:
            db.commit()
            return error_response(
                status_code=429,
                business_code=constants.rate_limited,
                message="Bạn đã gửi quá nhiều yêu cầu đăng ký. Vui lòng thử lại sau.",
                headers={
                    "Retry-After": str(max(int(attempt["retry_after"]), 1)),
                    "Cache-Control": "no-store",
                },
                settings=settings,
            )

    if query_one(
        db,
        query.FIND_EXISTING_USER,
        {"username": payload.username, "phone": payload.phone},
    ):
        for bucket in (ip_bucket, phone_bucket):
            execute_query(db, login_query.RECORD_FAILURE, {"bucket": bucket})
        db.commit()
        return error_response(
            status_code=409,
            business_code=constants.resource_conflict,
            message="Số điện thoại hoặc tên tài khoản đã được sử dụng.",
            headers={"Cache-Control": "no-store"},
            settings=settings,
        )
    if query_one(
        db,
        query.FIND_PENDING_REQUEST,
        {"username": payload.username, "phone": payload.phone},
    ):
        for bucket in (ip_bucket, phone_bucket):
            execute_query(db, login_query.RECORD_FAILURE, {"bucket": bucket})
        db.commit()
        return error_response(
            status_code=409,
            business_code=constants.resource_conflict,
            message="Số điện thoại hoặc tên tài khoản đang có yêu cầu chờ duyệt.",
            headers={"Cache-Control": "no-store"},
            settings=settings,
        )
    try:
        created = query_one(
            db,
            query.INSERT_REGISTRATION_REQUEST,
            {
                "full_name": payload.full_name,
                "birth_year": payload.birth_year,
                "phone": payload.phone,
                "username": payload.username,
                "password_hash": hash_password(payload.password.get_secret_value()),
            },
        )
        if created is None:
            raise RuntimeError("Không lưu được yêu cầu đăng ký khách hàng.")
        admins = query_many(db, query.LIST_GLOBAL_ADMINS)
        message = f"Khách hàng {payload.full_name} ({payload.phone}) vừa gửi yêu cầu đăng ký."
        for admin in admins:
            execute_query(
                db,
                query.INSERT_ADMIN_NOTIFICATION,
                {
                    "admin_id": admin["id"],
                    "message": message,
                    "registration_id": created["registrationId"],
                },
            )
        for bucket in (ip_bucket, phone_bucket):
            execute_query(db, login_query.RECORD_FAILURE, {"bucket": bucket})
        db.commit()
        return success_response(
            business_code=constants.created,
            message="Đã gửi yêu cầu đăng ký. Vui lòng chờ Admin duyệt và liên hệ tư vấn.",
            data=created,
            settings=settings,
        )
    except IntegrityError:
        db.rollback()
        return error_response(
            status_code=409,
            business_code=constants.resource_conflict,
            message="Số điện thoại hoặc tên tài khoản đang có yêu cầu chờ duyệt.",
            headers={"Cache-Control": "no-store"},
            settings=settings,
        )
    except Exception:
        db.rollback()
        raise
