"""Điều phối API nghiệp vụ Sale."""

from datetime import datetime
from typing import Annotated, Literal
from uuid import UUID

from fastapi import Depends, Path, Query, Request
from fastapi.responses import JSONResponse
from sqlalchemy.orm import Session

from app.core.database import get_db, query_one
from app.core.responses import ApiResponse, success_response
from app.modules.sale.api_sl07_list_sale_conversations import query
from app.modules.sale.read_views import _not_found, _range_error, _valid_range
from app.modules.sale.shared import _list_response
from app.utils.authorization import AuthenticatedPrincipal, get_active_sale


# Liệt kê các cuộc gọi và tin nhắn của một Lead thuộc Sale hiện tại.
def list_sale_conversations(
    lead_id: Annotated[UUID, Path(alias="leadId")],
    request: Request,
    principal: Annotated[AuthenticatedPrincipal, Depends(get_active_sale)],
    db: Annotated[Session, Depends(get_db)],
    kind: Literal["CALL", "MESSAGE"] | None = None,
    channel: Literal["PHONE", "SMS", "ZALO", "IN_APP_CALL"] | None = None,
    from_at: Annotated[datetime | None, Query(alias="from")] = None,
    to_at: Annotated[datetime | None, Query(alias="to")] = None,
    page: Annotated[int, Query(ge=1)] = 1,
    page_size: Annotated[int, Query(alias="pageSize", ge=1, le=100)] = 20,
) -> ApiResponse | JSONResponse:
    settings = request.app.state.settings
    if not _valid_range(from_at, to_at):
        return _range_error(settings)
    if (
        query_one(
            db,
            query.SQL_01,
            {"lead_id": lead_id, "sale_id": principal.user_id},
        )
        is None
    ):
        return _not_found(settings)
    source = query.SQL_02
    rows, meta = _list_response(
        db,
        rows_sql=query.SQL_03 + source + query.SQL_04,
        count_sql=query.SQL_05 + source,
        params={
            "lead_id": lead_id,
            "sale_id": principal.user_id,
            "kind": kind,
            "channel": channel,
            "from_at": from_at,
            "to_at": to_at,
        },
        page=page,
        page_size=page_size,
    )
    return success_response(data=rows, meta=meta, settings=settings)
