"""View điều phối API 11 Admin."""

from typing import Annotated
from uuid import UUID

from fastapi import Depends, Path, Request
from fastapi.responses import JSONResponse
from sqlalchemy.orm import Session

from app.core.config import Settings
from app.core.database import get_db, query_one
from app.core.responses import ApiResponse, success_response
from app.core.security.authorization import AuthenticatedPrincipal
from app.modules.admin.api_ad11_get_project_request import query
from app.modules.admin.shared import (
    _assignment_resource,
    _resource_not_found,
    get_global_admin,
)


# Đọc hồ sơ bàn giao chi tiết và assignment hiện tại.
def get_project_request(
    request_id: Annotated[UUID, Path(alias="requestId")],
    request: Request,
    principal: Annotated[AuthenticatedPrincipal, Depends(get_global_admin)],
    db: Annotated[Session, Depends(get_db)],
) -> ApiResponse | JSONResponse:
    settings: Settings = request.app.state.settings
    row = query_one(
        db,
        query.SQL_001,
        {"request_id": request_id},
    )
    if row is None:
        return _resource_not_found(settings)
    assignment = query_one(
        db,
        query.SQL_002,
        {"request_id": request_id},
    )
    row["assignment"] = _assignment_resource(assignment)
    return success_response(data=row, settings=settings)
