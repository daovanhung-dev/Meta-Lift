"""Operational health endpoints."""

from typing import Annotated

from fastapi import APIRouter, Depends
from fastapi.responses import JSONResponse
from sqlalchemy import text
from sqlalchemy.exc import SQLAlchemyError
from sqlalchemy.orm import Session

from app.core.constants import SYSTEM_UNAVAILABLE
from app.core.database import execute_query, get_db
from app.core.responses import ApiResponse, error_response, success_response
from app.core.trace import get_trace_id

router = APIRouter(tags=["health"])
DatabaseSession = Annotated[Session, Depends(get_db)]


@router.get("/health/live", response_model=None)
def liveness() -> ApiResponse:
    """Report that the application process can serve HTTP requests."""
    return success_response(
        data={"status": "live"},
        message="Ứng dụng đang hoạt động.",
    )


@router.get("/health/ready", response_model=None)
def readiness(db: DatabaseSession) -> ApiResponse | JSONResponse:
    """Check the database dependency before marking the application ready."""
    try:
        execute_query(db, text("SELECT 1"))
    except SQLAlchemyError:
        return error_response(
            status_code=503,
            business_code=SYSTEM_UNAVAILABLE,
            message="Hệ thống tạm thời chưa sẵn sàng.",
            trace_id=get_trace_id(),
        )

    return success_response(
        data={"status": "ready"},
        message="Ứng dụng sẵn sàng phục vụ.",
    )
