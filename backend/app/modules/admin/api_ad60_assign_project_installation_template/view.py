"""Điều phối API mẫu lắp đặt."""

from typing import Annotated
from uuid import UUID

from fastapi import Path, Request
from fastapi.responses import JSONResponse

from app.core.database import execute_query, query_one
from app.core.responses import ApiResponse, error_response, success_response
from app.modules.admin.api_ad60_assign_project_installation_template import query
from app.modules.admin.installation_templates import (
    DB,
    Admin,
    AssignProjectTemplateRequest,
)
from app.modules.admin.shared import _audit


# Gán hoặc cập nhật mẫu checklist lắp đặt cho một dự án chưa khởi tạo InstallationPlan.
def assign_project_installation_template(
    project_id: Annotated[UUID, Path(alias="projectId")],
    payload: AssignProjectTemplateRequest,
    request: Request,
    db: DB,
    admin: Admin,
) -> ApiResponse | JSONResponse:
    settings = request.app.state.settings
    try:
        project = query_one(
            db,
            query.SQL_01,
            {"project_id": project_id},
        )
        if project is None:
            db.rollback()
            return error_response(
                status_code=404,
                business_code=settings.constants.resource_not_found,
                message="Không tìm thấy dự án.",
                settings=settings,
            )
        existing_plan = query_one(
            db,
            query.SQL_02,
            {"project_id": project_id},
        )
        if existing_plan is not None:
            db.rollback()
            return error_response(
                status_code=409,
                business_code=settings.constants.resource_state_conflict,
                message="Dự án đã có kế hoạch lắp đặt, không thể đổi mẫu.",
                settings=settings,
            )
        template = query_one(
            db,
            query.SQL_03,
            {"template_id": payload.template_id},
        )
        if template is None:
            db.rollback()
            return error_response(
                status_code=404,
                business_code=settings.constants.resource_not_found,
                message="Không tìm thấy mẫu lắp đặt đang hiệu lực.",
                settings=settings,
            )
        execute_query(
            db,
            query.SQL_04,
            {
                "project_id": project_id,
                "template_id": payload.template_id,
                "actor_id": admin.user_id,
            },
        )
        _audit(
            db,
            actor_id=admin.user_id,
            action="PROJECT_INSTALLATION_TEMPLATE_ASSIGNED",
            entity_type="PROJECT",
            entity_id=project_id,
            reason=f"{template['shaftType']}:{template['version']}",
        )
        db.commit()
        return success_response(data={"projectId": project_id, **template}, settings=settings)
    except Exception:
        db.rollback()
        raise
