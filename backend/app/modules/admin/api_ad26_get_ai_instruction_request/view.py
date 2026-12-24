"""View điều phối API 26 Admin."""

from typing import Annotated
from uuid import UUID

from fastapi import Depends, Path, Request
from fastapi.responses import JSONResponse
from sqlalchemy.orm import Session

from app.core.config import Settings
from app.core.database import get_db, query_one
from app.core.responses import ApiResponse, success_response
from app.core.security.authorization import AuthenticatedPrincipal
from app.modules.admin.api_ad26_get_ai_instruction_request import query
from app.modules.admin.shared import (
    _resource_not_found,
    get_global_admin,
)


# Đọc một yêu cầu AI cùng finding và chỉ thị nếu đã được trả lời.
def get_ai_instruction_request(
    request_id: Annotated[UUID, Path(alias="requestId")],
    request: Request,
    principal: Annotated[AuthenticatedPrincipal, Depends(get_global_admin)],
    db: Annotated[Session, Depends(get_db)],
) -> ApiResponse | JSONResponse:
    settings: Settings = request.app.state.settings
    row = query_one(
        db,
        query.SQL_001,
        {"id": request_id},
    )
    if row is None:
        return _resource_not_found(settings)
    return success_response(data=row, settings=settings)
