"""View điều phối danh sách lịch khảo sát/kiểm tra của Customer."""

from typing import Annotated, Literal
from uuid import UUID

from fastapi import Depends, Path, Query, Request
from fastapi.responses import JSONResponse
from sqlalchemy.orm import Session

from app.core.config import Settings
from app.core.database import get_db
from app.core.responses import ApiResponse, error_response
from app.core.security.authorization import AuthenticatedPrincipal, get_active_customer
from app.modules.guest.api_gu08_list_customer_visit_schedules import query
from app.modules.guest.shared import (
    OffsetDateTime,
    has_project_link,
    list_page,
    not_found,
    site_belongs_to_project,
)


# Liệt kê lịch của Project liên kết theo site, purpose, trạng thái và thời gian.
def list_customer_visit_schedules(
    project_id: Annotated[UUID, Path(alias="projectId")],
    request: Request,
    principal: Annotated[AuthenticatedPrincipal, Depends(get_active_customer)],
    db: Annotated[Session, Depends(get_db)],
    site_id: Annotated[UUID | None, Query(alias="siteId")] = None,
    purpose: Literal["INITIAL_SURVEY", "PIT", "CONSTRUCTION_CHECK"] | None = None,
    status: Literal["SCHEDULED", "CANCELLED", "SUPERSEDED"] | None = None,
    from_at: Annotated[OffsetDateTime | None, Query(alias="from")] = None,
    to_at: Annotated[OffsetDateTime | None, Query(alias="to")] = None,
    page: Annotated[int, Query(ge=1)] = 1,
    page_size: Annotated[int, Query(alias="pageSize", ge=1, le=100)] = 20,
) -> ApiResponse | JSONResponse:
    settings: Settings = request.app.state.settings
    if from_at is not None and to_at is not None and from_at > to_at:
        return error_response(
            status_code=400,
            business_code=settings.constants.invalid_query,
            message="Tham số from không được sau to.",
            settings=settings,
        )
    if not has_project_link(db, project_id, principal.user_id):
        return not_found(settings)
    if site_id is not None and not site_belongs_to_project(db, project_id, site_id):
        return not_found(settings)
    return list_page(
        db,
        rows_sql=query.SQL_ROWS,
        count_sql=query.SQL_COUNT,
        params={
            "project_id": project_id,
            "customer_id": principal.user_id,
            "site_id": site_id,
            "purpose": purpose,
            "status": status,
            "from_at": from_at,
            "to_at": to_at,
        },
        page=page,
        page_size=page_size,
        settings=settings,
        message="Lấy danh sách lịch Project thành công.",
    )
