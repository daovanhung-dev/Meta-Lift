"""View điều phối danh sách notification in-app của Customer."""

from typing import Annotated, Literal

from fastapi import Depends, Query, Request
from fastapi.responses import JSONResponse
from sqlalchemy.orm import Session

from app.core.config import Settings
from app.core.database import get_db
from app.core.responses import ApiResponse, error_response
from app.core.security.authorization import AuthenticatedPrincipal, get_active_customer
from app.modules.guest.api_gu13_list_customer_notifications import query
from app.modules.guest.shared import OffsetDateTime, list_page


# Chỉ trả notification gửi tới userId của Customer đang đăng nhập.
def list_customer_notifications(
    request: Request,
    principal: Annotated[AuthenticatedPrincipal, Depends(get_active_customer)],
    db: Annotated[Session, Depends(get_db)],
    kind: Literal["INITIAL_SURVEY_SCHEDULED"] | None = None,
    is_read: Annotated[bool | None, Query(alias="isRead")] = None,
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
    return list_page(
        db,
        rows_sql=query.SQL_ROWS,
        count_sql=query.SQL_COUNT,
        params={
            "customer_id": principal.user_id,
            "kind": kind,
            "is_read": is_read,
            "from_at": from_at,
            "to_at": to_at,
        },
        page=page,
        page_size=page_size,
        settings=settings,
        message="Lấy danh sách notification Customer thành công.",
    )
