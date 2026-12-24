"""View điều phối API 12 Admin."""

from typing import Annotated

from fastapi import Depends, Query, Request
from sqlalchemy.orm import Session

from app.core.config import Settings
from app.core.database import get_db
from app.core.responses import ApiResponse
from app.core.security.authorization import AuthenticatedPrincipal
from app.modules.admin.api_ad12_list_technicians import query
from app.modules.admin.shared import (
    _list_response,
    get_global_admin,
)


# Liệt kê tài khoản Technician đang hoạt động để Admin lựa chọn.
def list_technicians(
    request: Request,
    principal: Annotated[AuthenticatedPrincipal, Depends(get_global_admin)],
    db: Annotated[Session, Depends(get_db)],
    q: str | None = None,
    page: Annotated[int, Query(ge=1)] = 1,
    page_size: Annotated[int, Query(alias="pageSize", ge=1, le=100)] = 20,
) -> ApiResponse:
    settings: Settings = request.app.state.settings
    params: dict[str, object] = {"q": f"%{q.strip()}%" if q and q.strip() else None}
    where = """role = 'TECHNICIAN' AND is_active = TRUE
        AND (CAST(:q AS TEXT) IS NULL OR display_name ILIKE :q OR username ILIKE :q)"""
    return _list_response(
        db,
        rows_sql=query.SQL_001.format(_arg0=where),
        count_sql=query.SQL_002.format(_arg0=where),
        params=params,
        page=page,
        page_size=page_size,
        settings=settings,
    )
