"""View điều phối API AD32."""

from typing import Annotated, Literal
from uuid import UUID

from fastapi import Depends, Query, Request
from fastapi.responses import JSONResponse
from sqlalchemy.orm import Session

from app.core.config import Settings
from app.core.database import get_db
from app.core.responses import ApiResponse, ErrorDetail, error_response
from app.core.security.authorization import AuthenticatedPrincipal, get_active_admin
from app.modules.admin.api_ad32_list_leads import query
from app.modules.admin.shared import OffsetDateTime, _list_response


# Liệt kê lead theo Sale, tiềm năng và thời gian tạo.
def list_leads(
    request: Request,
    principal: Annotated[AuthenticatedPrincipal, Depends(get_active_admin)],
    db: Annotated[Session, Depends(get_db)],
    q: str | None = None,
    sale_id: Annotated[UUID | None, Query(alias="saleId")] = None,
    potential: Literal["HOT", "WARM", "COOL", "COLD", "UNKNOWN", "NOT_INTERESTED"] | None = None,
    from_at: Annotated[OffsetDateTime | None, Query(alias="from")] = None,
    to_at: Annotated[OffsetDateTime | None, Query(alias="to")] = None,
    page: Annotated[int, Query(ge=1)] = 1,
    page_size: Annotated[int, Query(alias="pageSize", ge=1, le=100)] = 20,
) -> ApiResponse | JSONResponse:
    settings: Settings = request.app.state.settings
    if (
        principal.admin_scope == "SALES_MANAGER"
        and sale_id is not None
        and sale_id not in principal.managed_sale_ids
    ):
        return error_response(
            status_code=404,
            business_code=settings.constants.resource_not_found,
            message="Không tìm thấy tài nguyên.",
            settings=settings,
        )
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
        "q": f"%{q.strip()}%" if q and q.strip() else None,
        "sale_id": sale_id,
        "potential": potential,
        "from_at": from_at,
        "to_at": to_at,
        "manager_scope": principal.admin_scope == "SALES_MANAGER",
        "managed_sale_ids": list(principal.managed_sale_ids),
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
