"""Điều phối API quy trình kỹ thuật."""

from uuid import UUID

from app.core.database import query_many
from app.core.responses import ApiResponse, success_response
from app.modules.qt_kt_workflow.api_wf01_list_my_responsibilities import query
from app.modules.qt_kt_workflow.shared import (
    DB,
    Principal,
)


# Giao danh sách chức trách cho tài khoản và ghi người cấp quyền.
def list_my_responsibilities(
    principal: Principal,
    db: DB,
    user_id: UUID | None = None,
) -> ApiResponse:
    target = (
        user_id
        if principal.role == "ADMIN" and principal.admin_scope == "GLOBAL"
        else principal.user_id
    )
    rows = query_many(
        db,
        query.SELECT_STAFF_RESPONSIBILITIES_01,
        {"user": target},
    )
    return success_response(data={"userId": target, "responsibilities": rows})
