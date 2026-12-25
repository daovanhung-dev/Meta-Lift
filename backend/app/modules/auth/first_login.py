from typing import Annotated
from uuid import UUID

from fastapi import APIRouter, Depends, Request, Response
from fastapi.responses import JSONResponse
from pydantic import BaseModel, ConfigDict, Field, SecretStr
from sqlalchemy.orm import Session

from app.core.database import execute_query, get_db, query_one
from app.core.responses import ApiResponse, error_response, success_response
from app.core.security.access_token import InvalidAccessToken, decode_access_token
from app.core.security.password import hash_password

router = APIRouter(prefix="/auth", tags=["auth"])


# Nhận vé đổi mật khẩu và mật khẩu mới, che cả hai trong biểu diễn dữ liệu.
class FirstPassword(BaseModel):
    model_config = ConfigDict(extra="forbid")
    changeTicket: SecretStr = Field(max_length=2048)
    newPassword: SecretStr = Field(min_length=12, max_length=1024)


# Chỉ cho dùng vé lần đầu khi tài khoản vẫn đang chờ đổi mật khẩu.
@router.post("/first-password", response_model=ApiResponse)
def change_first_password(
    payload: FirstPassword,
    request: Request,
    response: Response,
    db: Annotated[Session, Depends(get_db)],
) -> ApiResponse | JSONResponse:
    settings = request.app.state.settings
    response.headers["Cache-Control"] = "no-store"
    try:
        claims = decode_access_token(payload.changeTicket.get_secret_value(), settings=settings)
        if claims.get("purpose") != "first_login" or "role" in claims:
            raise ValueError
        user_id = UUID(claims["sub"])
    except (InvalidAccessToken, ValueError, KeyError, TypeError):
        return error_response(status_code=401, settings=settings)
    password = payload.newPassword.get_secret_value()
    if not password.strip() or password.strip() == settings.constants.customer_initial_password:
        return error_response(status_code=422, message="Hãy chọn mật khẩu mới.", settings=settings)
    account = query_one(
        db,
        """SELECT id FROM metalift.user_accounts
        WHERE id=:id AND role='CUSTOMER' AND first_login_pending AND is_active FOR UPDATE""",
        {"id": user_id},
    )
    if not account:
        db.rollback()
        return error_response(status_code=401, settings=settings)
    execute_query(
        db,
        """UPDATE metalift.user_accounts SET password_hash=:password,
        first_login_pending=false, updated_at=now() WHERE id=:id""",
        {"id": user_id, "password": hash_password(password)},
    )
    execute_query(
        db,
        """UPDATE metalift.auth_refresh_tokens SET revoked_at=now()
        WHERE user_id=:id AND revoked_at IS NULL""",
        {"id": user_id},
    )
    execute_query(
        db,
        """INSERT INTO metalift.audit_events
        (actor_id,actor_role,action,entity_type,entity_id)
        VALUES (:id,'CUSTOMER','FIRST_PASSWORD_CHANGED','USER_ACCOUNT',:id)""",
        {"id": user_id},
    )
    db.commit()
    return success_response(data={"changed": True}, settings=settings)
