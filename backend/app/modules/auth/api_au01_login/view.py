"""Xử lý đăng nhập và giới hạn số lần xác thực thất bại."""

import hashlib
from datetime import timedelta
from functools import lru_cache
from uuid import uuid4

from fastapi.responses import JSONResponse
from sqlalchemy.exc import InterfaceError, OperationalError
from sqlalchemy.orm import Session

from app.core.config import Settings
from app.core.database import execute_query, query_one
from app.core.responses import ApiResponse, error_response, success_response
from app.core.security.access_token import create_access_token
from app.core.security.password import hash_password, needs_password_rehash, verify_password
from app.core.security.refresh_token import generate_refresh_token, hash_refresh_token
from app.modules.auth.api_au01_login import query
from app.modules.auth.api_au01_login.models import LoginData, LoginRequest, LoginUser


# Tạo hash giả để yêu cầu không tìm thấy tài khoản vẫn thực hiện Argon2id.
@lru_cache(maxsize=1)
def dummy_password_hash() -> str:
    return hash_password(str(uuid4()))


# Xác thực thông tin đăng nhập và cập nhật bộ đếm trong cùng transaction.
def login(
    request: LoginRequest, db: Session, settings: Settings, client_ip: str
) -> ApiResponse | JSONResponse:
    constants = settings.constants
    try:
        account = query_one(db, query.FIND_ACCOUNT, {"identifier": request.identifier})
        identity = str(account["id"]) if account else request.identifier
        account_bucket = "account:" + hashlib.sha256(identity.encode()).hexdigest()
        ip_bucket = "ip:" + hashlib.sha256(client_ip.encode()).hexdigest()
        # Khóa IP trước để request đã bị giới hạn không tạo thêm bucket định danh.
        buckets = (ip_bucket, account_bucket)
        for bucket in buckets:
            result = (
                execute_query(
                    db,
                    query.LOCK_ATTEMPT,
                    {"bucket": bucket, "window_seconds": constants.login_window_seconds},
                )
                .mappings()
                .one()
            )
            if result["failures"] >= constants.login_attempt_limit:
                db.commit()
                return error_response(
                    status_code=429,
                    business_code=constants.rate_limited,
                    message="Bạn đã vượt giới hạn đăng nhập. Vui lòng thử lại sau.",
                    headers={"Retry-After": str(max(int(result["retry_after"]), 1))},
                    settings=settings,
                )

        password = request.password.get_secret_value()
        stored_hash = account["password_hash"] if account else None
        valid = verify_password(password, stored_hash or dummy_password_hash())
        if not account or not stored_hash or not valid or not account["is_active"]:
            for bucket in buckets:
                execute_query(db, query.RECORD_FAILURE, {"bucket": bucket})
            db.commit()
            return error_response(
                status_code=401,
                business_code=constants.invalid_login,
                message="Thông tin đăng nhập không hợp lệ.",
                settings=settings,
            )

        if account["first_login_pending"]:
            ticket = create_access_token(
                {"sub": str(account["id"]), "purpose": "first_login", "jti": str(uuid4())},
                expires_delta=timedelta(minutes=constants.first_login_minutes),
                settings=settings,
            )
            execute_query(db, query.CLEAR_ATTEMPT, {"bucket": account_bucket})
            db.commit()
            return success_response(
                data={"mustChangePassword": True, "changeTicket": ticket},
                message="Vui lòng đổi mật khẩu trước khi tiếp tục.",
                settings=settings,
            )
        user = LoginUser(
            id=str(account["id"]), displayName=account["display_name"], role=account["role"]
        )
        token = create_access_token(
            {"sub": user.id, "role": user.role, "jti": str(uuid4())},
            settings=settings,
        )
        refresh_token = generate_refresh_token()
        session_id = uuid4()
        password_hash = (
            hash_password(password) if needs_password_rehash(stored_hash) else stored_hash
        )
        execute_query(db, query.RECORD_LOGIN, {"id": user.id, "password_hash": password_hash})
        execute_query(
            db,
            query.CREATE_REFRESH_TOKEN,
            {
                "token_hash": hash_refresh_token(refresh_token, settings=settings),
                "session_id": session_id,
                "user_id": account["id"],
                "expires_in_days": settings.refresh_token_expire_days,
            },
        )
        execute_query(db, query.DELETE_EXPIRED_REFRESH_TOKENS)
        execute_query(db, query.CLEAR_ATTEMPT, {"bucket": account_bucket})
        db.commit()
        data = LoginData(
            accessToken=token,
            refreshToken=refresh_token,
            expiresIn=settings.jwt_access_token_expire_minutes * 60,
            refreshExpiresIn=settings.refresh_token_expire_days * 24 * 60 * 60,
            user=user,
        )
        return success_response(data=data, message="Đăng nhập thành công.", settings=settings)
    except (OperationalError, InterfaceError):
        db.rollback()
        return error_response(
            status_code=503,
            business_code=constants.system_unavailable,
            message="Hệ thống tạm thời chưa sẵn sàng.",
            settings=settings,
        )
    except Exception:
        db.rollback()
        raise
