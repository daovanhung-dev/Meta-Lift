"""View điều phối API AD33."""

from typing import Annotated
from uuid import UUID

from fastapi import Depends, Path, Request
from fastapi.responses import JSONResponse
from sqlalchemy.orm import Session

from app.core.config import Settings
from app.core.database import execute_query, get_db, query_many, query_one
from app.core.responses import ApiResponse, success_response
from app.core.security.authorization import AuthenticatedPrincipal, get_active_admin
from app.modules.admin.api_ad33_get_lead import query
from app.modules.admin.shared import _resource_not_found


# Đọc lead, insight gần nhất và các tham chiếu yêu cầu hợp đồng.
def get_lead(
    lead_id: Annotated[UUID, Path(alias="leadId")],
    request: Request,
    principal: Annotated[AuthenticatedPrincipal, Depends(get_active_admin)],
    db: Annotated[Session, Depends(get_db)],
) -> ApiResponse | JSONResponse:
    settings: Settings = request.app.state.settings
    lead = query_one(db, query.SQL_LEAD, {"lead_id": lead_id})
    if lead is None:
        return _resource_not_found(settings)
    if (
        principal.admin_scope == "SALES_MANAGER"
        and lead["saleId"] not in principal.managed_sale_ids
    ):
        return _resource_not_found(settings)
    lead["contractRequestRefs"] = query_many(
        db,
        query.SQL_CONTRACT_REQUESTS,
        {"lead_id": lead_id},
    )
    lead["careSummary"] = query_one(db, query.SQL_CARE_SUMMARY, {"lead_id": lead_id})
    lead["activitySummary"] = query_one(db, query.SQL_ACTIVITY_SUMMARY, {"lead_id": lead_id})
    lead["communications"] = lead["activitySummary"]["communicationCount"]
    lead["followUp"] = lead["activitySummary"]["nextFollowUp"]
    execute_query(
        db,
        query.SQL_AUDIT_READ,
        {"actor_id": principal.user_id, "entity_id": lead_id},
    )
    db.commit()
    return success_response(data=lead, settings=settings)
