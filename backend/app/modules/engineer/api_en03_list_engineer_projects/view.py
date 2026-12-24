"""View điều phối API 03 Engineer."""

from typing import Annotated, Literal

from fastapi import Depends, Query, Request
from fastapi.responses import JSONResponse
from sqlalchemy.orm import Session

from app.core.config import Settings
from app.core.database import get_db
from app.core.responses import ApiResponse
from app.core.security.authorization import AuthenticatedPrincipal, get_active_technician
from app.modules.engineer.api_en03_list_engineer_projects import query
from app.modules.engineer.shared import list_response


# Tìm Project theo giai đoạn, tên, mã hoặc địa chỉ với trạng thái assignment lọc được.
def list_engineer_projects(
    request: Request,
    principal: Annotated[AuthenticatedPrincipal, Depends(get_active_technician)],
    db: Annotated[Session, Depends(get_db)],
    stage: Literal["HANDOVER", "INITIAL_SURVEY", "CONSTRUCTION_TO_OH", "INSTALLATION", "COMPLETED"]
    | None = None,
    q: Annotated[str | None, Query(max_length=255)] = None,
    assignment_status: Annotated[
        Literal["ACTIVE", "REPLACED"], Query(alias="assignmentStatus")
    ] = "ACTIVE",
    page: Annotated[int, Query(ge=1)] = 1,
    page_size: Annotated[int, Query(alias="pageSize", ge=1, le=100)] = 20,
) -> ApiResponse | JSONResponse:
    settings: Settings = request.app.state.settings
    search = q.strip() if q else None
    if search == "":
        search = None
    params: dict[str, object] = {
        "technician_id": principal.user_id,
        "stage": stage,
        "search": search,
        "assignment_status": assignment_status,
    }
    return list_response(
        db,
        rows_sql=query.SQL_ROWS,
        count_sql=query.SQL_COUNT,
        params=params,
        page=page,
        page_size=page_size,
        settings=settings,
        message="Lấy danh sách Project thành công.",
    )
