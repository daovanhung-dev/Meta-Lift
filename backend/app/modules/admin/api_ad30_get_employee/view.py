"""View điều phối API AD30."""

from typing import Annotated
from uuid import UUID

from fastapi import Depends, Path, Query, Request
from fastapi.responses import JSONResponse
from sqlalchemy.orm import Session

from app.core.config import Settings
from app.core.database import get_db, query_one
from app.core.responses import ApiResponse, ErrorDetail, error_response, success_response
from app.core.security.authorization import AuthenticatedPrincipal
from app.modules.admin.api_ad30_get_employee import query
from app.modules.admin.shared import OffsetDateTime, _resource_not_found, get_global_admin


# Đọc hồ sơ nhân viên và các chỉ số có nguồn dữ liệu thực.
def get_employee(
    employee_id: Annotated[UUID, Path(alias="employeeId")],
    request: Request,
    principal: Annotated[AuthenticatedPrincipal, Depends(get_global_admin)],
    db: Annotated[Session, Depends(get_db)],
    from_at: Annotated[OffsetDateTime | None, Query(alias="from")] = None,
    to_at: Annotated[OffsetDateTime | None, Query(alias="to")] = None,
) -> ApiResponse | JSONResponse:
    settings: Settings = request.app.state.settings
    if from_at is not None and to_at is not None and from_at >= to_at:
        return error_response(
            status_code=422,
            business_code=settings.constants.invalid_field,
            message="Khoảng thời gian cần thỏa mãn from < to.",
            errors=[
                ErrorDetail(
                    field="to",
                    code=settings.constants.invalid_field,
                    message="to phải lớn hơn from.",
                )
            ],
            settings=settings,
        )
    employee = query_one(
        db,
        query.SQL_EMPLOYEE,
        {"employee_id": employee_id, "from_at": from_at, "to_at": to_at},
    )
    if employee is None:
        return _resource_not_found(settings)
    employee["activitySummary"] = {
        "lastLoginAt": employee.pop("lastActivityAt"),
        "reportingPeriod": (
            {"from": from_at, "to": to_at} if from_at is not None or to_at is not None else None
        ),
    }
    employee["performanceSummary"] = {
        "feedbackAverage": employee.pop("feedbackAverage"),
        "feedbackCount": employee.pop("feedbackCount"),
        "careEvaluationAverage": employee.pop("careEvaluationAverage"),
        "careEvaluationCount": employee.pop("careEvaluationCount"),
    }
    employee["workloadSummary"] = {
        "leadCount": employee.pop("leadCount"),
        "activeProjectCount": employee.pop("activeProjectCount"),
        "upcomingVisitCount": employee.pop("upcomingVisitCount"),
        "overdueVisitCount": employee.pop("overdueVisitCount"),
    }
    employee["recentActivities"] = None
    return success_response(data=employee, settings=settings)
