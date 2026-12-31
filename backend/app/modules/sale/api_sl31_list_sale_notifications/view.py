"""Điều phối API nghiệp vụ Sale."""

from datetime import datetime
from typing import Annotated, Literal

from fastapi import Depends, Query, Request
from fastapi.responses import JSONResponse
from sqlalchemy.orm import Session

from app.core.database import get_db
from app.core.responses import ApiResponse, success_response
from app.modules.sale.api_sl31_list_sale_notifications import query
from app.modules.sale.read_views import _range_error, _valid_range
from app.modules.sale.shared import _list_response
from app.utils.authorization import AuthenticatedPrincipal, get_active_sale


# Liệt kê notification in-app thuộc Sale theo loại, trạng thái đọc và thời gian.
def list_sale_notifications(
    request: Request,
    principal: Annotated[AuthenticatedPrincipal, Depends(get_active_sale)],
    db: Annotated[Session, Depends(get_db)],
    kind: (
        Literal[
            "CARE_INSIGHT",
            "CONTRACT_REQUEST_DECISION",
            "INITIAL_SURVEY_SCHEDULED",
            "LEAD_ASSIGNED",
            "FOLLOW_UP",
            "ADDRESS_CHANGE",
        ]
        | None
    ) = None,
    is_read: Annotated[bool | None, Query(alias="isRead")] = None,
    from_at: Annotated[datetime | None, Query(alias="from")] = None,
    to_at: Annotated[datetime | None, Query(alias="to")] = None,
    page: Annotated[int, Query(ge=1)] = 1,
    page_size: Annotated[int, Query(alias="pageSize", ge=1, le=100)] = 20,
) -> ApiResponse | JSONResponse:
    settings = request.app.state.settings
    if not _valid_range(from_at, to_at):
        return _range_error(settings)
    source = query.SQL_01
    rows, meta = _list_response(
        db,
        rows_sql=query.SQL_02 + source + query.SQL_03,
        count_sql=query.SQL_04 + source,
        params={
            "sale_id": principal.user_id,
            "kind": kind,
            "is_read": is_read,
            "from_at": from_at,
            "to_at": to_at,
        },
        page=page,
        page_size=page_size,
    )
    return success_response(data=rows, meta=meta, settings=settings)
