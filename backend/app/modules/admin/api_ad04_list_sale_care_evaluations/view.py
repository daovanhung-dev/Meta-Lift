"""View điều phối API 04 Admin."""

from typing import Annotated
from uuid import UUID

from fastapi import Depends, Path, Query, Request
from fastapi.responses import JSONResponse
from sqlalchemy.orm import Session

from app.core.config import Settings
from app.core.database import get_db, query_one
from app.core.responses import ApiResponse
from app.core.security.authorization import AuthenticatedPrincipal, get_active_admin
from app.modules.admin.api_ad04_list_sale_care_evaluations import query
from app.modules.admin.shared import (
    OffsetDateTime,
    _list_response,
    _resource_not_found,
    _sale_scope_error,
)


# Liệt kê điểm chăm sóc và bằng chứng của một Sale được phép xem.
def list_care_evaluations(
    sale_id: Annotated[UUID, Path(alias="saleId")],
    request: Request,
    principal: Annotated[AuthenticatedPrincipal, Depends(get_active_admin)],
    db: Annotated[Session, Depends(get_db)],
    lead_id: Annotated[UUID | None, Query(alias="leadId")] = None,
    from_at: Annotated[OffsetDateTime | None, Query(alias="from")] = None,
    to_at: Annotated[OffsetDateTime | None, Query(alias="to")] = None,
    page: Annotated[int, Query(ge=1)] = 1,
    page_size: Annotated[int, Query(alias="pageSize", ge=1, le=100)] = 20,
) -> ApiResponse | JSONResponse:
    settings: Settings = request.app.state.settings
    scope_error = _sale_scope_error(principal, sale_id, settings)
    if scope_error:
        return scope_error
    sale = query_one(
        db,
        query.SQL_001,
        {"sale_id": sale_id},
    )
    if sale is None:
        return _resource_not_found(settings)
    params: dict[str, object] = {
        "sale_id": sale_id,
        "lead_id": lead_id,
        "from_at": from_at,
        "to_at": to_at,
    }
    where = """sale_id = :sale_id AND (CAST(:lead_id AS UUID) IS NULL OR lead_id = :lead_id)
        AND (CAST(:from_at AS TIMESTAMPTZ) IS NULL OR evaluated_at >= :from_at)
        AND (CAST(:to_at AS TIMESTAMPTZ) IS NULL OR evaluated_at <= :to_at)"""
    rows_sql = query.SQL_002.format(_arg0=where)
    return _list_response(
        db,
        rows_sql=rows_sql,
        count_sql=query.SQL_003.format(_arg0=where),
        params=params,
        page=page,
        page_size=page_size,
        settings=settings,
    )
