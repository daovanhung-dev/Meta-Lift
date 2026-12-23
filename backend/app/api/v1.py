"""Router API phiên bản v1."""

from typing import Annotated

from fastapi import APIRouter, Depends, Request, Response
from fastapi.responses import JSONResponse
from sqlalchemy.orm import Session

from app.core.database import get_db
from app.core.responses import ApiResponse
from app.modules.auth.api_au01_login.models import LoginRequest
from app.modules.auth.api_au01_login.view import login
from app.modules.auth.api_au02_refresh.models import RefreshRequest
from app.modules.auth.api_au02_refresh.view import refresh_tokens

router = APIRouter(prefix="/api/v1")


# Tiếp nhận yêu cầu đăng nhập công khai và chuyển cho View xác thực.
@router.post("/auth/login", tags=["auth"], response_model=ApiResponse)
def login_endpoint(
    payload: LoginRequest,
    request: Request,
    response: Response,
    db: Annotated[Session, Depends(get_db)],
) -> ApiResponse | JSONResponse:
    result = login(
        payload,
        db,
        request.app.state.settings,
        request.headers.get("x-real-ip", request.client.host if request.client else "unknown"),
    )
    if isinstance(result, JSONResponse):
        result.headers["Cache-Control"] = "no-store"
    else:
        response.headers["Cache-Control"] = "no-store"
    return result


# Tiếp nhận refresh token và cấp một cặp token mới cho phiên thiết bị.
@router.post("/auth/refresh", tags=["auth"], response_model=ApiResponse)
def refresh_endpoint(
    payload: RefreshRequest,
    request: Request,
    response: Response,
    db: Annotated[Session, Depends(get_db)],
) -> ApiResponse | JSONResponse:
    result = refresh_tokens(payload, db, request.app.state.settings)
    if isinstance(result, JSONResponse):
        result.headers["Cache-Control"] = "no-store"
    else:
        response.headers["Cache-Control"] = "no-store"
    return result
