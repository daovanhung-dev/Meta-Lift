"""View điều phối API 01 Admin."""

from typing import Annotated

from fastapi import Depends, Request
from sqlalchemy.orm import Session

from app.core.config import Settings
from app.core.database import get_db, query_one
from app.core.responses import ApiResponse, success_response
from app.core.security.authorization import AuthenticatedPrincipal, get_active_admin
from app.modules.admin.api_ad01_get_admin_session import query


# Trả session Admin cùng scope, Sale được giao và quyền hiển thị.
def admin_session(
    request: Request,
    principal: Annotated[AuthenticatedPrincipal, Depends(get_active_admin)],
    db: Annotated[Session, Depends(get_db)],
) -> ApiResponse:
    settings: Settings = request.app.state.settings
    account = query_one(
        db,
        query.SQL_001,
        {"id": principal.user_id},
    )
    permissions = ["admin:read", "sales:read"]
    if principal.admin_scope == "GLOBAL":
        permissions.append("project:assign")
    return success_response(
        data={
            "adminId": principal.user_id,
            "displayName": account["display_name"] if account else "",
            "role": "Admin",
            "adminScope": principal.admin_scope,
            "managedSaleIds": list(principal.managed_sale_ids),
            "permissions": permissions,
        },
        settings=settings,
    )
