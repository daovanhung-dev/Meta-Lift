"""View điều phối API AD52."""

from typing import Annotated
from uuid import UUID

from fastapi import Depends, Query, Request
from fastapi.responses import JSONResponse
from sqlalchemy.orm import Session

from app.core.config import Settings
from app.core.database import get_db
from app.core.responses import ApiResponse, ErrorDetail, error_response
from app.core.security.authorization import AuthenticatedPrincipal
from app.modules.admin.api_ad52_list_audit_logs import query
from app.modules.admin.shared import OffsetDateTime, _list_response, get_global_admin


# Liệt kê audit metadata đã lưu mà không nhận biểu thức truy vấn tự do.
def list_audit_logs(
    request: Request,
    principal: Annotated[AuthenticatedPrincipal, Depends(get_global_admin)],
    db: Annotated[Session, Depends(get_db)],
    actor_id: Annotated[UUID | None, Query(alias="actorId")] = None,
    action: Annotated[str | None, Query(min_length=1, max_length=100)] = None,
    resource_type: Annotated[
        str | None, Query(alias="resourceType", min_length=1, max_length=100)
    ] = None,
    resource_id: Annotated[UUID | None, Query(alias="resourceId")] = None,
    from_at: Annotated[OffsetDateTime | None, Query(alias="from")] = None,
    to_at: Annotated[OffsetDateTime | None, Query(alias="to")] = None,
    page: Annotated[int, Query(ge=1)] = 1,
    page_size: Annotated[int, Query(alias="pageSize", ge=1, le=100)] = 20,
) -> ApiResponse | JSONResponse:
    settings: Settings = request.app.state.settings
    if from_at is not None and to_at is not None and from_at >= to_at:
        return error_response(
            status_code=422,
            business_code=settings.constants.invalid_field,
            message="Khoảng thời gian cần thỏa mãn from < to.",
            errors=[
                ErrorDetail(
                    field="to",
                    code=settings.constants.invalid_field,
                    message="to phải lớn hơn from.",
                )
            ],
            settings=settings,
        )
    params: dict[str, object] = {
        "actor_id": actor_id,
        "action": action,
        "resource_type": resource_type,
        "resource_id": resource_id,
        "from_at": from_at,
        "to_at": to_at,
    }
    return _list_response(
        db,
        rows_sql=query.SQL_ROWS,
        count_sql=query.SQL_COUNT,
        params=params,
        page=page,
        page_size=page_size,
        settings=settings,
    )
