"""View điều phối API 01 Engineer."""

from typing import Annotated

from fastapi import Depends, Request
from fastapi.responses import JSONResponse
from sqlalchemy.orm import Session

from app.core.config import Settings
from app.core.database import get_db, query_one
from app.core.responses import ApiResponse, error_response, success_response
from app.core.security.authorization import AuthenticatedPrincipal, get_active_technician
from app.modules.engineer.api_en01_get_engineer_session import query


# Trả thông tin tài khoản và số phân công ACTIVE từ access token hiện hành.
def get_engineer_session(
    request: Request,
    principal: Annotated[AuthenticatedPrincipal, Depends(get_active_technician)],
    db: Annotated[Session, Depends(get_db)],
) -> ApiResponse | JSONResponse:
    settings: Settings = request.app.state.settings
    session = query_one(db, query.SQL_SESSION, {"technician_id": principal.user_id})
    if session is None:
        return error_response(status_code=404, settings=settings)
    return success_response(data=session, settings=settings)
