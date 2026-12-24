"""View điều phối timeline tiến độ Project cho Customer."""

from datetime import UTC, datetime
from typing import Annotated
from uuid import UUID

from fastapi import Depends, Path, Query, Request
from fastapi.responses import JSONResponse
from sqlalchemy.orm import Session

from app.core.config import Settings
from app.core.database import get_db, query_many, query_one
from app.core.responses import ApiResponse, error_response, success_response
from app.core.security.authorization import AuthenticatedPrincipal, get_active_customer
from app.modules.guest.api_gu07_get_customer_project_progress import query
from app.modules.guest.shared import OffsetDateTime, not_found, page_meta, site_belongs_to_project


# Trả các sự kiện tiến độ công khai theo thời gian tăng dần.
def get_customer_project_progress(
    project_id: Annotated[UUID, Path(alias="projectId")],
    request: Request,
    principal: Annotated[AuthenticatedPrincipal, Depends(get_active_customer)],
    db: Annotated[Session, Depends(get_db)],
    site_id: Annotated[UUID | None, Query(alias="siteId")] = None,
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
    if site_id is not None and not site_belongs_to_project(db, project_id, site_id):
        return not_found(settings)
    params = {
        "project_id": project_id,
        "customer_id": principal.user_id,
        "site_id": site_id,
        "from_at": from_at,
        "to_at": to_at,
    }
    project = query_one(db, query.SQL_STAGE, params)
    if project is None:
        return not_found(settings)
    count_row = query_one(db, query.SQL_COUNT, params)
    total = int(count_row["total"]) if count_row else 0
    events = query_many(
        db,
        query.SQL_EVENTS,
        {**params, "limit": page_size, "offset": (page - 1) * page_size},
    )
    return success_response(
        message="Lấy tiến độ Project thành công.",
        data={
            "projectId": project_id,
            "stage": project["stage"],
            "asOf": datetime.now(UTC),
            "events": events,
        },
        meta=page_meta(page, page_size, total),
        settings=settings,
    )
