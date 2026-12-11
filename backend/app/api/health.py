"""Operational health endpoints."""

from typing import Annotated

from fastapi import APIRouter, Depends, Request
from fastapi.responses import JSONResponse
from sqlalchemy import text
from sqlalchemy.exc import SQLAlchemyError
from sqlalchemy.orm import Session

from app.core.config import Settings
from app.core.database import execute_query, get_db
from app.core.responses import ApiResponse, error_response, success_response
from app.core.trace import get_trace_id

router = APIRouter(tags=["health"])
DatabaseSession = Annotated[Session, Depends(get_db)]


# Xác nhận tiến trình ứng dụng đang nhận và phục vụ được request.
@router.get("/health/live", response_model=None)
def liveness(request: Request) -> ApiResponse:
    """Report that the application process can serve HTTP requests."""
    return success_response(
        data={"status": "live"},
        message="Ứng dụng đang hoạt động.",
        settings=request.app.state.settings,
    )


# Kiểm tra database trước khi báo ứng dụng đã sẵn sàng nhận việc.
@router.get("/health/ready", response_model=None)
def readiness(request: Request, db: DatabaseSession) -> ApiResponse | JSONResponse:
    """Check the database dependency before marking the application ready."""
    settings: Settings = request.app.state.settings
    try:
        execute_query(db, text("SELECT 1"))
    except SQLAlchemyError:
        return error_response(
            status_code=503,
            business_code=settings.constants.system_unavailable,
            message="Hệ thống tạm thời chưa sẵn sàng.",
            trace_id=get_trace_id(),
            settings=settings,
        )

    return success_response(
        data={"status": "ready"},
        message="Ứng dụng sẵn sàng phục vụ.",
        settings=settings,
    )
