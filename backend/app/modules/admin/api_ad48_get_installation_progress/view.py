"""View điều phối API AD48."""

from typing import Annotated
from uuid import UUID

from fastapi import Depends, Path, Request
from fastapi.responses import JSONResponse
from sqlalchemy.orm import Session

from app.core.config import Settings
from app.core.database import get_db, query_one
from app.core.responses import ApiResponse, success_response
from app.core.security.authorization import AuthenticatedPrincipal
from app.modules.admin.api_ad48_get_installation_progress import query
from app.modules.admin.shared import _resource_not_found, get_global_admin


# Trả kế hoạch lắp đặt hoặc trạng thái cấu hình còn thiếu mà không suy ra hoàn tất.
def get_installation_progress(
    project_id: Annotated[UUID, Path(alias="projectId")],
    site_id: Annotated[UUID, Path(alias="siteId")],
    request: Request,
    principal: Annotated[AuthenticatedPrincipal, Depends(get_global_admin)],
    db: Annotated[Session, Depends(get_db)],
) -> ApiResponse | JSONResponse:
    settings: Settings = request.app.state.settings
    site = query_one(db, query.SQL_SITE, {"project_id": project_id, "site_id": site_id})
    if site is None:
        return _resource_not_found(settings)
    plan = query_one(db, query.SQL_PLAN, {"project_id": project_id})
    if plan is not None:
        return success_response(
            data={
                **site,
                **plan,
                "installationStatus": ("COMPLETED" if plan["completedAt"] else "IN_PROGRESS"),
            },
            settings=settings,
        )
    assignment = query_one(db, query.SQL_TEMPLATE_ASSIGNMENT, {"project_id": project_id})
    if assignment is None:
        return success_response(
            message="Chưa có template lắp đặt được cấu hình cho dự án.",
            data={
                **site,
                "installationStatus": "NOT_CONFIGURED",
                "shaftType": None,
                "milestones": [],
                "progressSummary": None,
                "blockingIssues": ["INSTALLATION_TEMPLATE_NOT_CONFIGURED"],
            },
            settings=settings,
        )
    return success_response(
        data={
            **site,
            **assignment,
            "installationStatus": "NOT_STARTED",
            "milestones": [],
            "progressSummary": {"requiredMilestoneCount": None, "completedMilestoneCount": 0},
        },
        settings=settings,
    )
