"""Điều phối API thông tin chủ nhà."""

from uuid import UUID

from fastapi import Request
from fastapi.responses import JSONResponse

from app.core.database import query_one
from app.core.responses import ApiResponse, error_response, success_response
from app.modules.sale.api_on02_read_address import query
from app.modules.sale.onboarding import (
    Customer,
    Database,
)


# Đọc địa chỉ đang chờ xác nhận từ đúng tài khoản được liên kết.
def read_address(
    project_id: UUID, request: Request, guest: Customer, db: Database
) -> ApiResponse | JSONResponse:
    settings = request.app.state.settings
    row = query_one(
        db,
        query.SQL_01,
        {"id": project_id, "actor": guest.user_id},
    )
    if not row:
        return error_response(status_code=404, settings=settings)
    return success_response(data=row, settings=settings)
