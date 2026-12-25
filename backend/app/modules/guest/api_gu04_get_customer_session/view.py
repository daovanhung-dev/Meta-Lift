"""View điều phối API lấy thông tin session Customer."""

from typing import Annotated

from fastapi import Depends, Request
from fastapi.responses import JSONResponse
from sqlalchemy.orm import Session

from app.core.config import Settings
from app.core.database import get_db, query_one
from app.core.responses import ApiResponse, success_response
from app.core.security.authorization import AuthenticatedPrincipal, get_active_customer
from app.modules.guest.api_gu04_get_customer_session import query
from app.modules.guest.shared import mask_phone, not_found


# Trả danh tính Customer hiện tại và số Project đã được Sale liên kết.
def get_customer_session(
    request: Request,
    principal: Annotated[AuthenticatedPrincipal, Depends(get_active_customer)],
    db: Annotated[Session, Depends(get_db)],
) -> ApiResponse | JSONResponse:
    settings: Settings = request.app.state.settings
    account = query_one(db, query.SQL_SESSION, {"customer_id": principal.user_id})
    if account is None:
        return not_found(settings)
    return success_response(
        message="Lấy session Customer thành công.",
        data={
            "userId": account["userId"],
            "displayName": account["displayName"],
            "role": "CUSTOMER",
            "phoneMasked": mask_phone(account["phone"]) if account["phone"] else None,
            "phoneVerifiedAt": account["phoneVerifiedAt"],
            "linkedProjectCount": int(account["linkedProjectCount"]),
        },
        settings=settings,
    )
