"""View điều phối API 04 Engineer."""

from typing import Annotated
from uuid import UUID

from fastapi import Depends, Path, Request
from fastapi.responses import JSONResponse
from sqlalchemy.orm import Session

from app.core.config import Settings
from app.core.database import get_db, query_many, query_one
from app.core.responses import ApiResponse, error_response, success_response
from app.core.security.authorization import AuthenticatedPrincipal, get_active_technician
from app.modules.engineer.api_en04_get_engineer_project import query
from app.modules.engineer.shared import project_read_access


# Trả chủ nhà, Site, lịch sử liên hệ và tóm tắt lắp đặt trong phạm vi assignment.
def get_engineer_project(
    project_id: Annotated[UUID, Path(alias="projectId")],
    request: Request,
    principal: Annotated[AuthenticatedPrincipal, Depends(get_active_technician)],
    db: Annotated[Session, Depends(get_db)],
) -> ApiResponse | JSONResponse:
    settings: Settings = request.app.state.settings
    _scope, scope_error = project_read_access(db, project_id, principal.user_id, settings)
    if scope_error is not None:
        return scope_error
    project = query_one(
        db,
        query.SQL_PROJECT,
        {"project_id": project_id, "technician_id": principal.user_id},
    )
    if project is None:
        return error_response(status_code=404, settings=settings)
    assignment = {
        "assignmentId": project.pop("assignmentId"),
        "technicianId": project.pop("technicianId"),
        "status": project.pop("assignmentStatus"),
        "assignedAt": project.pop("assignedAt"),
    }
    project["activeAssignment"] = assignment
    project["sites"] = query_many(db, query.SQL_SITES, {"project_id": project_id})
    project["handoverSupport"] = query_one(db, query.SQL_HANDOVER, {"project_id": project_id})
    project["recentTechnicalContacts"] = query_many(
        db, query.SQL_CONTACTS, {"project_id": project_id}
    )
    project["recentVisitSchedules"] = query_many(db, query.SQL_VISITS, {"project_id": project_id})
    project["installationPlanSummary"] = query_one(
        db, query.SQL_INSTALLATION_PLAN, {"project_id": project_id}
    )
    project.pop("ownerAddress", None)
    owner_address = query_one(
        db,
        """SELECT coalesce(p.owner_address, cu.address, '') AS address
           FROM metalift.projects p LEFT JOIN metalift.customers cu ON cu.id = p.customer_id
           WHERE p.id = :project_id""",
        {"project_id": project_id},
    )
    project["owner"]["address"] = owner_address["address"] if owner_address else ""
    return success_response(data=project, settings=settings)
