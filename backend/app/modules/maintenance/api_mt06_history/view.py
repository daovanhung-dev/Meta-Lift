"""Điều phối API bảo trì."""

from uuid import UUID

from fastapi import Request

from app.core.database import query_many
from app.core.responses import ApiResponse, success_response
from app.modules.maintenance.api_mt06_history import query
from app.modules.maintenance.service import (
    DB,
    Guest,
)


# Cho khách xem lịch và kết quả thuộc dự án được liên kết.
def history(project: UUID, request: Request, db: DB, guest: Guest) -> ApiResponse:
    rows = query_many(
        db,
        query.SQL_01,
        {"project": project, "actor": guest.user_id},
    )
    return success_response(data=rows, settings=request.app.state.settings)
