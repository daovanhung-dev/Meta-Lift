"""View điều phối API 06 Admin."""

from typing import Annotated
from uuid import UUID

from fastapi import Depends, Path, Request
from fastapi.responses import JSONResponse
from sqlalchemy.orm import Session

from app.core.config import Settings
from app.core.database import get_db
from app.core.responses import ApiResponse, success_response
from app.core.security.authorization import AuthenticatedPrincipal
from app.modules.admin.shared import (
    _contract_detail,
    _resource_not_found,
    get_global_admin,
)


# Đọc chi tiết request hợp đồng dành cho Admin toàn cục.
def get_contract_request(
    request_id: Annotated[UUID, Path(alias="requestId")],
    request: Request,
    principal: Annotated[AuthenticatedPrincipal, Depends(get_global_admin)],
    db: Annotated[Session, Depends(get_db)],
) -> ApiResponse | JSONResponse:
    settings: Settings = request.app.state.settings
    resource = _contract_detail(db, request_id)
    if resource is None:
        return _resource_not_found(settings)
    return success_response(data=resource, settings=settings)
