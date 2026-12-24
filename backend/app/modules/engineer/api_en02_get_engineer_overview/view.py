"""View điều phối API 02 Engineer."""

from datetime import UTC, datetime
from typing import Annotated

from fastapi import Depends, Request
from sqlalchemy.orm import Session

from app.core.config import Settings
from app.core.database import get_db, query_many, query_one
from app.core.responses import ApiResponse, success_response
from app.core.security.authorization import AuthenticatedPrincipal, get_active_technician
from app.modules.engineer.api_en02_get_engineer_overview import query


# Tổng hợp số dự án, lịch sắp tới, báo cáo OH, checklist và thông báo chưa đọc.
def get_engineer_overview(
    request: Request,
    principal: Annotated[AuthenticatedPrincipal, Depends(get_active_technician)],
    db: Annotated[Session, Depends(get_db)],
) -> ApiResponse:
    settings: Settings = request.app.state.settings
    params = {"technician_id": principal.user_id}
    project_counts = {
        "HANDOVER": 0,
        "INITIAL_SURVEY": 0,
        "CONSTRUCTION_TO_OH": 0,
        "INSTALLATION": 0,
        "COMPLETED": 0,
    }
    for row in query_many(db, query.SQL_PROJECT_COUNTS, params):
        project_counts[row["stage"]] = int(row["total"])
    reports = query_one(db, query.SQL_CONSTRUCTION_REPORTS_REQUIRED, params) or {"total": 0}
    milestones = query_one(db, query.SQL_INCOMPLETE_MILESTONES, params) or {"total": 0}
    notifications = query_one(db, query.SQL_UNREAD_NOTIFICATIONS, params) or {"total": 0}
    data = {
        "projectCounts": project_counts,
        "upcomingVisits": query_many(db, query.SQL_UPCOMING_VISITS, params),
        "constructionReportsRequired": int(reports["total"]),
        "incompleteMilestones": int(milestones["total"]),
        "unreadNotifications": int(notifications["total"]),
        "asOf": datetime.now(UTC),
    }
    return success_response(data=data, settings=settings)
