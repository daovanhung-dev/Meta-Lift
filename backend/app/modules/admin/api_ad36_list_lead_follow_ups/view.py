"""View điều phối API AD36."""

from typing import Annotated, Literal
from uuid import UUID

from fastapi import Depends, Path, Query, Request
from fastapi.responses import JSONResponse
from sqlalchemy.orm import Session

from app.core.config import Settings
from app.core.database import get_db, query_one
from app.core.responses import ApiResponse, error_response
from app.core.security.authorization import AuthenticatedPrincipal, get_active_admin
from app.modules.admin.api_ad36_list_lead_follow_ups import query
from app.modules.admin.shared import OffsetDateTime, _list_response, _resource_not_found


# Liệt kê lịch chăm sóc theo phạm vi Sale mà Admin có thể xem.
def list_lead_follow_ups(
    lead_id: Annotated[UUID, Path(alias="leadId")],
    request: Request,
    principal: Annotated[AuthenticatedPrincipal, Depends(get_active_admin)],
    db: Annotated[Session, Depends(get_db)],
    status: Literal["SCHEDULED", "COMPLETED", "CANCELLED"] | None = None,
    from_at: Annotated[OffsetDateTime | None, Query(alias="from")] = None,
    to_at: Annotated[OffsetDateTime | None, Query(alias="to")] = None,
    page: Annotated[int, Query(ge=1)] = 1,
    page_size: Annotated[int, Query(alias="pageSize", ge=1, le=100)] = 20,
) -> ApiResponse | JSONResponse:
    settings: Settings = request.app.state.settings
    lead = query_one(db, query.SQL_LEAD, {"lead_id": lead_id})
    if lead is None:
        return _resource_not_found(settings)
    if (
        principal.admin_scope == "SALES_MANAGER"
        and lead["sale_id"] not in principal.managed_sale_ids
    ):
        return _resource_not_found(settings)
    if from_at is not None and to_at is not None and from_at >= to_at:
        return error_response(
            status_code=422,
            business_code=settings.constants.invalid_field,
            message="Khoảng thời gian cần thỏa mãn from < to.",
            settings=settings,
        )
    return _list_response(
        db,
        rows_sql=query.SQL_ROWS,
        count_sql=query.SQL_COUNT,
        params={
            "lead_id": lead_id,
            "status": status,
            "from_at": from_at,
            "to_at": to_at,
            "manager_scope": principal.admin_scope == "SALES_MANAGER",
            "managed_sale_ids": list(principal.managed_sale_ids),
        },
        page=page,
        page_size=page_size,
        settings=settings,
    )
