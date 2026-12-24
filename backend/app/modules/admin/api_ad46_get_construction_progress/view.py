"""View điều phối API AD46."""

from typing import Annotated
from uuid import UUID

from fastapi import Depends, Path, Request
from fastapi.responses import JSONResponse
from sqlalchemy.orm import Session

from app.core.config import Settings
from app.core.database import get_db, query_many, query_one
from app.core.responses import ApiResponse, success_response
from app.core.security.authorization import AuthenticatedPrincipal
from app.modules.admin.api_ad46_get_construction_progress import query
from app.modules.admin.shared import _resource_not_found, get_global_admin


# Trả tiến độ thực tế từ SiteVisit, số đo đã lưu và báo cáo OH.
def get_construction_progress(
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
    milestones = query_many(db, query.SQL_VISITS, {"project_id": project_id, "site_id": site_id})
    report = query_one(db, query.SQL_REPORT, {"project_id": project_id, "site_id": site_id})
    next_visit = query_one(
        db, query.SQL_NEXT_SCHEDULE, {"project_id": project_id, "site_id": site_id}
    )
    completed = sum(1 for item in milestones if item["status"] == "COMPLETED")
    if report is not None:
        completed += 1
    total = len(milestones) + 1
    data: dict[str, object] = {
        **site,
        "constructionStatus": (
            "COMPLETED" if report else ("IN_PROGRESS" if milestones else "NOT_STARTED")
        ),
        "currentMilestoneId": milestones[0]["siteVisitId"] if milestones else None,
        "milestones": milestones,
        "progressSummary": {
            "completedObservedMilestones": completed,
            "observedMilestoneCount": total,
            "completionRate": None,
            "reason": "Không có danh mục mốc bắt buộc được cấu hình.",
        },
        "nextVisitSchedule": next_visit,
        "constructionReportStatus": "COMPLETED" if report else "NOT_REPORTED",
        "constructionReport": report,
    }
    return success_response(data=data, settings=settings)
