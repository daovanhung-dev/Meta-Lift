"""View điều phối API 23 Admin."""

from typing import Annotated

from fastapi import Depends, Query, Request
from sqlalchemy.orm import Session

from app.core.config import Settings
from app.core.database import get_db
from app.core.responses import ApiResponse
from app.core.security.authorization import AuthenticatedPrincipal
from app.modules.admin.api_ad23_list_ai_findings import query
from app.modules.admin.shared import (
    OffsetDateTime,
    _list_response,
    get_global_admin,
)


# Liệt kê findings AI và lọc findings cần Admin đưa chỉ thị.
def list_ai_findings(
    request: Request,
    principal: Annotated[AuthenticatedPrincipal, Depends(get_global_admin)],
    db: Annotated[Session, Depends(get_db)],
    requires_instruction: Annotated[bool | None, Query(alias="requiresInstruction")] = None,
    from_at: Annotated[OffsetDateTime | None, Query(alias="from")] = None,
    to_at: Annotated[OffsetDateTime | None, Query(alias="to")] = None,
    page: Annotated[int, Query(ge=1)] = 1,
    page_size: Annotated[int, Query(alias="pageSize", ge=1, le=100)] = 20,
) -> ApiResponse:
    settings: Settings = request.app.state.settings
    params: dict[str, object] = {
        "requires_instruction": requires_instruction,
        "from_at": from_at,
        "to_at": to_at,
    }
    where = """(CAST(:requires_instruction AS BOOLEAN) IS NULL
            OR requires_instruction = :requires_instruction)
        AND (CAST(:from_at AS TIMESTAMPTZ) IS NULL OR detected_at >= :from_at)
        AND (CAST(:to_at AS TIMESTAMPTZ) IS NULL OR detected_at <= :to_at)"""
    return _list_response(
        db,
        rows_sql=query.SQL_001.format(_arg0=where),
        count_sql=query.SQL_002.format(_arg0=where),
        params=params,
        page=page,
        page_size=page_size,
        settings=settings,
    )
