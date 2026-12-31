"""Điều phối API hồ sơ thương mại."""

from fastapi import HTTPException

from app.core.database import query_one
from app.core.responses import ApiResponse, success_response
from app.modules.commercial.api_cm04_get_commercial_profile import query
from app.modules.commercial.shared import (
    DB,
    Admin,
)


# Admin đọc hồ sơ công ty được đưa vào bản chụp tài liệu mới.
def get_commercial_profile(principal: Admin, db: DB) -> ApiResponse:
    if principal.admin_scope != "GLOBAL":
        raise HTTPException(
            status_code=403, detail="Chỉ Admin toàn hệ thống được xem hồ sơ công ty."
        )
    row = query_one(
        db,
        query.SELECT_COMMERCIAL_PROFILES_01,
        {},
    )
    return success_response(data=row or {})
