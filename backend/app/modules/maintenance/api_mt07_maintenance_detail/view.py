"""Điều phối API bảo trì."""

from uuid import UUID

from fastapi import HTTPException, Request

from app.core.database import query_one
from app.core.responses import ApiResponse, success_response
from app.modules.maintenance.api_mt07_maintenance_detail import query
from app.modules.maintenance.service import (
    DB,
    Guest,
)


# Cho khách xem chi tiết một lượt bảo trì và đánh giá đã gửi nếu có.
def maintenance_detail(
    project: UUID, schedule_id: UUID, request: Request, db: DB, guest: Guest
) -> ApiResponse:
    row = query_one(
        db,
        query.SQL_01,
        {"project": project, "schedule_id": schedule_id, "actor": guest.user_id},
    )
    if row is None:
        raise HTTPException(404, "Không tìm thấy lượt bảo trì.")
    return success_response(data=row, settings=request.app.state.settings)
