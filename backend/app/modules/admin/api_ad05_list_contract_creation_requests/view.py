"""View điều phối API 05 Admin."""

from typing import Annotated, Literal
from uuid import UUID

from fastapi import Depends, Query, Request
from sqlalchemy.orm import Session

from app.core.config import Settings
from app.core.database import get_db, query_one
from app.core.responses import ApiResponse
from app.core.security.authorization import AuthenticatedPrincipal
from app.modules.admin.api_ad05_list_contract_creation_requests import query
from app.modules.admin.shared import (
    OffsetDateTime,
    _list_response,
    get_global_admin,
)


# Trả về trường danh sách yêu cầu hợp đồng, che CCCD và hỗ trợ bộ lọc.
def _contract_summary(db: Session, request_id: UUID) -> dict[str, object] | None:
    return query_one(
        db,
        query.SQL_001,
        {"request_id": request_id},
    )


# Liệt kê yêu cầu hợp đồng; mặc định chỉ hiển thị hàng đợi đang chờ.
def list_contract_requests(
    request: Request,
    principal: Annotated[AuthenticatedPrincipal, Depends(get_global_admin)],
    db: Annotated[Session, Depends(get_db)],
    status: Literal["PENDING", "APPROVED", "REJECTED", "NEEDS_INFO"] = "PENDING",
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
    where = """c.status = :status
        AND (CAST(:sale_id AS UUID) IS NULL OR c.sale_id = :sale_id)
        AND (CAST(:q AS TEXT) IS NULL OR c.customer_name ILIKE :q OR c.service_name ILIKE :q
            OR a.display_name ILIKE :q)
        AND (CAST(:from_at AS TIMESTAMPTZ) IS NULL OR c.submitted_at >= :from_at)
        AND (CAST(:to_at AS TIMESTAMPTZ) IS NULL OR c.submitted_at <= :to_at)"""
    source = query.SQL_002.format(_arg0=where)
    rows_sql = query.SQL_003.format(_arg0=source)
    return _list_response(
        db,
        rows_sql=rows_sql,
        count_sql=query.SQL_004.format(_arg0=source),
        params=params,
        page=page,
        page_size=page_size,
        settings=settings,
    )
