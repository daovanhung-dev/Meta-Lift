"""View điều phối API AD47."""

from typing import Annotated
from uuid import UUID

from fastapi import Depends, Path, Request
from fastapi.responses import JSONResponse
from sqlalchemy.orm import Session

from app.core.config import Settings
from app.core.database import get_db, query_one
from app.core.responses import ApiResponse, success_response
from app.core.security.authorization import AuthenticatedPrincipal
from app.modules.admin.api_ad47_get_construction_report import query
from app.modules.admin.shared import _resource_not_found, get_global_admin


# Trả báo cáo thật hoặc trạng thái chưa lập khi Project/Site hợp lệ.
def get_construction_report(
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
    report = query_one(db, query.SQL_REPORT, {"project_id": project_id, "site_id": site_id})
    return success_response(
        data={
            **site,
            "reportStatus": "COMPLETED" if report else "NOT_REPORTED",
            "report": report,
            "completionSummary": None,
            "missingRequirements": None,
        },
        settings=settings,
    )
