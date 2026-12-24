"""View điều phối API 02 Admin."""

from typing import Annotated

from fastapi import Depends, Request
from sqlalchemy.orm import Session

from app.core.config import Settings
from app.core.database import get_db, query_one
from app.core.responses import ApiResponse, success_response
from app.core.security.authorization import AuthenticatedPrincipal
from app.modules.admin.api_ad02_get_admin_overview import query
from app.modules.admin.shared import (
    get_global_admin,
)


# Tổng hợp số lượng công việc đang chờ và thông báo chưa đọc.
def admin_overview(
    request: Request,
    principal: Annotated[AuthenticatedPrincipal, Depends(get_global_admin)],
    db: Annotated[Session, Depends(get_db)],
) -> ApiResponse:
    settings: Settings = request.app.state.settings
    counts = query_one(
        db,
        query.SQL_001,
        {
            "admin_id": principal.user_id,
            "gps_threshold": settings.constants.gps_max_distance_meters,
            "business_timezone": settings.constants.business_timezone,
        },
    )
    if counts is None:
        raise RuntimeError("Truy vấn tổng quan không trả bản ghi kết quả.")
    return success_response(
        data={
            "pendingContractRequests": counts["contracts"],
            "pendingProjectRequests": counts["projects"],
            "pendingScheduleChangeRequests": counts["schedules"],
            "pendingLocationReviews": counts["locations"],
            "waitingAIInstructionRequests": counts["instructions"],
            "unreadNotifications": counts["notifications"],
            "sales": {
                "activeSaleCount": counts["active_sales"],
                "totalLeadCount": counts["total_leads"],
                "leadPotentialDistribution": counts["lead_potential_distribution"],
                "uncontactedLeadCount": counts["uncontacted_leads"],
                "overdueFollowUpCount": counts["overdue_follow_ups"],
                "signedContractCount": counts["signed_contracts"],
                "convertedLeadCount": counts["converted_leads"],
                "conversionRate": None,
                "reportingPeriod": None,
            },
            "employees": counts["employees"],
            "projects": {
                "stageDistribution": counts["project_stage_distribution"],
                "activeCount": counts["active_projects"],
                "overdueCount": counts["overdue_projects"],
            },
            "customers": counts["customer_summary"],
            "schedules": {
                "upcomingCount": counts["upcoming_schedules"],
                "overdueCount": counts["overdue_schedules"],
            },
            "construction": counts["construction_summary"],
            "installation": counts["installation_summary"],
            "maintenance": counts["maintenance_summary"],
            "ai": {
                "waitingInstructionCount": counts["instructions"],
                "executionStatusCounts": counts["ai_execution_status"],
                "instructionOutboxStatusCounts": counts["instruction_outbox_status"],
            },
            "asOf": counts["as_of"],
        },
        settings=settings,
    )
