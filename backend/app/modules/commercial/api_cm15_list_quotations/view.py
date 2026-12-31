"""Điều phối API hồ sơ thương mại."""

from fastapi import HTTPException

from app.core.database import query_many
from app.core.responses import ApiResponse, success_response
from app.modules.commercial.api_cm15_list_quotations import query
from app.modules.commercial.shared import (
    DB,
    Principal,
)


# Liệt kê báo giá để Admin phân công duyệt và Sale theo dõi.
def list_quotations(
    principal: Principal,
    db: DB,
    status: str | None = None,
) -> ApiResponse:
    if principal.role == "ADMIN" and principal.admin_scope == "GLOBAL":
        rows = query_many(
            db,
            query.SELECT_COMMERCIAL_QUOTATIONS_01,
            {"status": status},
        )
    elif principal.role == "SALE":
        rows = query_many(
            db,
            query.SELECT_COMMERCIAL_QUOTATIONS_02,
            {"sale": principal.user_id, "status": status},
        )
    else:
        raise HTTPException(status_code=403, detail="Không được xem báo giá.")
    return success_response(data=rows)
