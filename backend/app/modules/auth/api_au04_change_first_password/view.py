"""Điều phối API đổi mật khẩu đầu tiên."""

from typing import Annotated
from uuid import UUID

from fastapi import Depends, Request, Response
from fastapi.responses import JSONResponse
from sqlalchemy.orm import Session

from app.core.database import execute_query, get_db, query_one
from app.core.responses import ApiResponse, error_response, success_response
from app.core.security.access_token import InvalidAccessToken, decode_access_token
from app.core.security.password import hash_password
from app.modules.auth.api_au04_change_first_password import query
from app.modules.auth.api_au04_change_first_password.models import (
    FirstPassword,
)


# Chỉ cho dùng vé lần đầu khi tài khoản vẫn đang chờ đổi mật khẩu.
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
        query.SQL_01,
        {"id": user_id},
    )
    if not account:
        db.rollback()
        return error_response(status_code=401, settings=settings)
    execute_query(
        db,
        query.SQL_02,
        {"id": user_id, "password": hash_password(password)},
    )
    execute_query(
        db,
        query.SQL_03,
        {"id": user_id},
    )
    execute_query(
        db,
        query.SQL_04,
        {"id": user_id},
    )
    db.commit()
    return success_response(data={"changed": True}, settings=settings)
