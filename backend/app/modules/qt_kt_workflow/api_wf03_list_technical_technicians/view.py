"""Điều phối API quy trình kỹ thuật."""

from fastapi import HTTPException

from app.core.database import query_many
from app.core.responses import ApiResponse, success_response
from app.modules.qt_kt_workflow.api_wf03_list_technical_technicians import query
from app.modules.qt_kt_workflow.shared import (
    DB,
    Principal,
    _has_responsibility,
)


# Liệt kê Kỹ thuật viên đang hoạt động cho TP Kỹ thuật phân công theo site.
def list_technical_technicians(
    principal: Principal,
    db: DB,
) -> ApiResponse:
    if not (
        (principal.role == "ADMIN" and principal.admin_scope == "GLOBAL")
        or _has_responsibility(db, principal.user_id, "TECHNICAL_MANAGER")
    ):
        raise HTTPException(status_code=403, detail="Cần quyền Admin GLOBAL hoặc TP Kỹ thuật.")
    rows = query_many(
        db,
        query.SELECT_USER_ACCOUNTS_01,
    )
    return success_response(data=rows)
