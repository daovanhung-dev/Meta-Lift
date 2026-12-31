"""Điều phối API nghiệp vụ Sale."""

from typing import Annotated

from fastapi import Depends, Request
from sqlalchemy.orm import Session

from app.core.database import get_db, query_one
from app.core.responses import ApiResponse, success_response
from app.modules.sale.api_sl01_get_sale_session import query
from app.utils.authorization import AuthenticatedPrincipal, get_active_sale


# Tải session Sale đang hoạt động để dựng quyền phía client.
def get_sale_session(
    request: Request,
    principal: Annotated[AuthenticatedPrincipal, Depends(get_active_sale)],
    db: Annotated[Session, Depends(get_db)],
) -> ApiResponse:
    settings = request.app.state.settings
    row = query_one(
        db,
        query.SQL_01,
        {"user_id": principal.user_id},
    )
    if row is None:
        return success_response(data=None, settings=settings)
    return success_response(
        data={**row, "role": "SALE", "permissions": ["leads:read", "leads:write"]},
        settings=settings,
    )
