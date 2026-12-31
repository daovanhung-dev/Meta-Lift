"""Điều phối API hồ sơ thương mại."""

from fastapi import HTTPException

from app.core.database import query_many, query_one
from app.core.responses import ApiResponse, success_response
from app.modules.commercial.api_cm23_list_commercial_contracts import query
from app.modules.commercial.shared import (
    DB,
    Principal,
)


# Liệt kê hợp đồng đã ký để Sale và Kế toán mở các đề nghị thu.
def list_commercial_contracts(principal: Principal, db: DB) -> ApiResponse:
    is_global_admin = principal.role == "ADMIN" and principal.admin_scope == "GLOBAL"
    is_accounting = (
        query_one(
            db,
            query.SELECT_STAFF_RESPONSIBILITIES_01,
            {"user": principal.user_id},
        )
        is not None
    )
    if is_global_admin or is_accounting:
        rows = query_many(
            db,
            query.SELECT_CONTRACTS_02,
            {},
        )
    elif principal.role == "SALE":
        rows = query_many(
            db,
            query.SELECT_CONTRACTS_03,
            {"sale": principal.user_id},
        )
    else:
        raise HTTPException(status_code=403, detail="Không được xem hồ sơ hợp đồng thương mại.")
    return success_response(data=rows)
