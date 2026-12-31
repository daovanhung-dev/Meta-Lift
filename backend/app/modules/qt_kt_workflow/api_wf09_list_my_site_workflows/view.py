"""Điều phối API quy trình kỹ thuật."""

from app.core.database import query_many
from app.core.responses import ApiResponse, success_response
from app.modules.qt_kt_workflow.api_wf09_list_my_site_workflows import query
from app.modules.qt_kt_workflow.shared import (
    DB,
    Principal,
)


# Liệt kê công trình người dùng có thể xử lý theo vai trò hoặc chức trách.
def list_my_site_workflows(principal: Principal, db: DB) -> ApiResponse:
    rows = query_many(
        db,
        query.SELECT_SITE_WORKFLOWS_01,
        {
            "role": principal.role,
            "scope": principal.admin_scope,
            "actor": principal.user_id,
        },
    )
    return success_response(data=rows)
