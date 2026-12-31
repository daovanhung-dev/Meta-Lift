"""Điều phối API phiên trình duyệt."""

from typing import Annotated

from fastapi import Depends, Request, Response
from fastapi.responses import JSONResponse
from sqlalchemy.orm import Session

from app.core.config import Settings
from app.core.database import execute_query, get_db, query_one
from app.core.responses import ApiResponse, success_response
from app.core.security.refresh_token import hash_refresh_token
from app.modules.auth.api_au02_refresh import query as refresh_query
from app.modules.auth.web_session import (
    _clear_session_cookies,
    _is_same_origin,
    _origin_error,
)


# Thu hồi phiên hiện tại trong PostgreSQL và xóa cookie trình duyệt.
def web_logout(
    request: Request,
    response: Response,
    db: Annotated[Session, Depends(get_db)],
) -> ApiResponse | JSONResponse:
    settings: Settings = request.app.state.settings
    response.headers["Cache-Control"] = "no-store"
    if not _is_same_origin(request):
        return _origin_error(settings)
    refresh_token = request.cookies.get(settings.constants.web_refresh_cookie_name)
    if refresh_token:
        record = query_one(
            db,
            refresh_query.FIND_REFRESH_TOKEN_FOR_LOGOUT,
            {"token_hash": hash_refresh_token(refresh_token, settings=settings)},
        )
        if record is not None:
            execute_query(
                db,
                refresh_query.REVOKE_SESSION,
                {"session_id": record["session_id"]},
            )
            db.commit()
        else:
            db.rollback()
    _clear_session_cookies(response, settings=settings)
    return success_response(data={"loggedOut": True}, settings=settings)
