"""View điều phối danh sách Project đã liên kết với Customer."""

from typing import Annotated, Literal

from fastapi import Depends, Query, Request
from sqlalchemy.orm import Session

from app.core.config import Settings
from app.core.database import get_db
from app.core.responses import ApiResponse
from app.core.security.authorization import AuthenticatedPrincipal, get_active_customer
from app.modules.guest.api_gu05_list_customer_projects import query
from app.modules.guest.shared import list_page


# Liệt kê Project theo stage và chỉ trong phạm vi Customer đang đăng nhập.
def list_customer_projects(
    request: Request,
    principal: Annotated[AuthenticatedPrincipal, Depends(get_active_customer)],
    db: Annotated[Session, Depends(get_db)],
    stage: Literal["HANDOVER", "INITIAL_SURVEY", "CONSTRUCTION_TO_OH", "INSTALLATION", "COMPLETED"]
    | None = None,
    page: Annotated[int, Query(ge=1)] = 1,
    page_size: Annotated[int, Query(alias="pageSize", ge=1, le=100)] = 20,
) -> ApiResponse:
    settings: Settings = request.app.state.settings
    return list_page(
        db,
        rows_sql=query.SQL_ROWS,
        count_sql=query.SQL_COUNT,
        params={"customer_id": principal.user_id, "stage": stage},
        page=page,
        page_size=page_size,
        settings=settings,
        message="Lấy danh sách Project thành công.",
    )
