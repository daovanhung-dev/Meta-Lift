"""View điều phối API 10 Admin."""

from typing import Annotated, Literal
from uuid import UUID

from fastapi import Depends, Query, Request
from sqlalchemy.orm import Session

from app.core.config import Settings
from app.core.database import get_db
from app.core.responses import ApiResponse
from app.core.security.authorization import AuthenticatedPrincipal
from app.modules.admin.api_ad10_list_project_requests import query
from app.modules.admin.shared import (
    OffsetDateTime,
    _list_response,
    get_global_admin,
)


# Liệt kê project request theo trạng thái, Sale, từ khóa và thời gian.
def list_project_requests(
    request: Request,
    principal: Annotated[AuthenticatedPrincipal, Depends(get_global_admin)],
    db: Annotated[Session, Depends(get_db)],
    status: Literal["SUBMITTED", "ASSIGNED"] = "SUBMITTED",
    sale_id: Annotated[UUID | None, Query(alias="saleId")] = None,
    q: str | None = None,
    from_at: Annotated[OffsetDateTime | None, Query(alias="from")] = None,
    to_at: Annotated[OffsetDateTime | None, Query(alias="to")] = None,
    page: Annotated[int, Query(ge=1)] = 1,
    page_size: Annotated[int, Query(alias="pageSize", ge=1, le=100)] = 20,
) -> ApiResponse:
    settings: Settings = request.app.state.settings
    params: dict[str, object] = {
        "status": status,
        "sale_id": sale_id,
        "q": f"%{q.strip()}%" if q and q.strip() else None,
        "from_at": from_at,
        "to_at": to_at,
    }
    where = """pr.status = :status AND (CAST(:sale_id AS UUID) IS NULL OR pr.sale_id = :sale_id)
        AND (CAST(:q AS TEXT) IS NULL OR pr.owner_details->>'fullName' ILIKE :q
            OR pr.owner_details->>'address' ILIKE :q OR sale.display_name ILIKE :q)
        AND (CAST(:from_at AS TIMESTAMPTZ) IS NULL OR pr.submitted_at >= :from_at)
        AND (CAST(:to_at AS TIMESTAMPTZ) IS NULL OR pr.submitted_at <= :to_at)"""
    source = query.SQL_001.format(_arg0=where)
    rows_sql = query.SQL_002.format(_arg0=source)
    return _list_response(
        db,
        rows_sql=rows_sql,
        count_sql=query.SQL_003.format(_arg0=source),
        params=params,
        page=page,
        page_size=page_size,
        settings=settings,
    )
