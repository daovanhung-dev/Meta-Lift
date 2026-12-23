"""Refresh-token validation and rotation orchestration."""

from uuid import uuid4

from fastapi.responses import JSONResponse
from sqlalchemy.exc import InterfaceError, OperationalError
from sqlalchemy.orm import Session

from app.core.config import Settings
from app.core.database import execute_query, query_one
from app.core.responses import ApiResponse, error_response, success_response
from app.core.security.access_token import create_access_token
from app.core.security.refresh_token import generate_refresh_token, hash_refresh_token
from app.modules.auth.api_au02_refresh import query
from app.modules.auth.api_au02_refresh.models import RefreshData, RefreshRequest


# Xác minh refresh token, phát hiện replay và xoay token trong một transaction.
def refresh_tokens(
    request: RefreshRequest, db: Session, settings: Settings
) -> ApiResponse | JSONResponse:
    constants = settings.constants
    presented_token = request.refreshToken.get_secret_value()
    presented_hash = hash_refresh_token(presented_token, settings=settings)

    try:
        record = query_one(db, query.FIND_REFRESH_TOKEN, {"token_hash": presented_hash})
        if record is None:
            db.rollback()
            return error_response(
                status_code=401,
                business_code=constants.invalid_credentials,
                message="Phiên đăng nhập không hợp lệ hoặc đã hết hạn.",
                settings=settings,
            )

        session_id = record["session_id"]
        if record["consumed_at"] is not None:
            execute_query(db, query.REVOKE_SESSION, {"session_id": session_id})
            db.commit()
            return error_response(
                status_code=401,
                business_code=constants.invalid_credentials,
                message="Phiên đăng nhập đã bị thu hồi. Vui lòng đăng nhập lại.",
                settings=settings,
            )

        if record["revoked_at"] is not None or record["is_expired"]:
            db.rollback()
            return error_response(
                status_code=401,
                business_code=constants.invalid_credentials,
                message="Phiên đăng nhập không hợp lệ hoặc đã hết hạn.",
                settings=settings,
            )

        if not record["is_active"]:
            execute_query(db, query.REVOKE_SESSION, {"session_id": session_id})
            db.commit()
            return error_response(
                status_code=401,
                business_code=constants.invalid_session,
                message="Tài khoản không còn phiên đăng nhập hợp lệ.",
                settings=settings,
            )

        next_refresh_token = generate_refresh_token()
        next_access_token = create_access_token(
            {
                "sub": str(record["user_id"]),
                "role": record["role"],
                "jti": str(uuid4()),
            },
            settings=settings,
        )
        execute_query(db, query.CONSUME_REFRESH_TOKEN, {"token_hash": presented_hash})
        expiry = query_one(
            db,
            query.EXTEND_SESSION_EXPIRY,
            {
                "session_id": session_id,
                "expires_in_days": settings.refresh_token_expire_days,
            },
        )
        if expiry is None:
            raise RuntimeError("Refresh session expiry could not be extended")
        execute_query(
            db,
            query.CREATE_REFRESH_TOKEN,
            {
                "token_hash": hash_refresh_token(next_refresh_token, settings=settings),
                "session_id": session_id,
                "user_id": record["user_id"],
                "expires_at": expiry["expires_at"],
            },
        )
        db.commit()
        data = RefreshData(
            accessToken=next_access_token,
            refreshToken=next_refresh_token,
            expiresIn=settings.jwt_access_token_expire_minutes * 60,
            refreshExpiresIn=settings.refresh_token_expire_days * 24 * 60 * 60,
        )
        return success_response(
            data=data,
            message="Phiên đăng nhập đã được làm mới.",
            settings=settings,
        )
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
