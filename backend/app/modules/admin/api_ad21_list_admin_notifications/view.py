"""View điều phối API 21 Admin."""

from typing import Annotated, Literal

from fastapi import Depends, Query, Request
from sqlalchemy.orm import Session

from app.core.config import Settings
from app.core.database import get_db
from app.core.responses import ApiResponse
from app.core.security.authorization import AuthenticatedPrincipal
from app.modules.admin.api_ad21_list_admin_notifications import query
from app.modules.admin.shared import (
    OffsetDateTime,
    _list_response,
    get_global_admin,
)


# Liệt kê thông báo của Admin hiện tại theo loại, trạng thái đọc và ngày.
def list_admin_notifications(
    request: Request,
    principal: Annotated[AuthenticatedPrincipal, Depends(get_global_admin)],
    db: Annotated[Session, Depends(get_db)],
    kind: Literal[
        "CONTRACT_REQUEST",
        "PROJECT_REQUEST",
        "SCHEDULE_CHANGE_REQUEST",
        "LOCATION_REVIEW",
        "AI_FINDING",
        "AI_INSTRUCTION_REQUEST",
    ]
    | None = None,
    is_read: Annotated[bool | None, Query(alias="isRead")] = None,
    from_at: Annotated[OffsetDateTime | None, Query(alias="from")] = None,
    to_at: Annotated[OffsetDateTime | None, Query(alias="to")] = None,
    page: Annotated[int, Query(ge=1)] = 1,
    page_size: Annotated[int, Query(alias="pageSize", ge=1, le=100)] = 20,
) -> ApiResponse:
    settings: Settings = request.app.state.settings
    params: dict[str, object] = {
        "admin_id": principal.user_id,
        "kind": kind,
        "is_read": is_read,
        "from_at": from_at,
        "to_at": to_at,
    }
    where = """recipient_admin_id = :admin_id
        AND (CAST(:kind AS TEXT) IS NULL OR kind = :kind)
        AND (CAST(:is_read AS BOOLEAN) IS NULL OR (read_at IS NOT NULL) = :is_read)
        AND (CAST(:from_at AS TIMESTAMPTZ) IS NULL OR created_at >= :from_at)
        AND (CAST(:to_at AS TIMESTAMPTZ) IS NULL OR created_at <= :to_at)"""
    return _list_response(
        db,
        rows_sql=query.SQL_001.format(_arg0=where),
        count_sql=query.SQL_002.format(_arg0=where),
        params=params,
        page=page,
        page_size=page_size,
        settings=settings,
    )
