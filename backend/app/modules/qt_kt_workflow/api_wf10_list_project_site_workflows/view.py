"""Điều phối API quy trình kỹ thuật."""

from typing import Annotated
from uuid import UUID

from fastapi import HTTPException, Path

from app.core.database import query_many, query_one
from app.core.responses import ApiResponse, success_response
from app.modules.qt_kt_workflow.api_wf10_list_project_site_workflows import query
from app.modules.qt_kt_workflow.shared import (
    DB,
    Principal,
)


# Liệt kê các công trình trong dự án theo phạm vi người dùng hiện tại.
def list_project_site_workflows(
    project_id: Annotated[UUID, Path()],
    principal: Principal,
    db: DB,
) -> ApiResponse:
    access = query_one(
        db,
        query.SELECT_PROJECTS_01,
        {
            "project": project_id,
            "role": principal.role,
            "scope": principal.admin_scope,
            "actor": principal.user_id,
        },
    )
    if access is None:
        raise HTTPException(status_code=404, detail="Không tìm thấy dự án trong phạm vi tài khoản.")
    rows = query_many(
        db,
        query.SELECT_SITE_WORKFLOW_STEPS_02,
        {"project": project_id},
    )
    return success_response(data=rows)
