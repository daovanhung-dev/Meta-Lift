"""View điều phối API AD53."""

from typing import Annotated
from uuid import UUID

from fastapi import Depends, Path, Request
from fastapi.responses import JSONResponse
from sqlalchemy.orm import Session

from app.core.config import Settings
from app.core.database import get_db, query_one
from app.core.responses import ApiResponse, success_response
from app.core.security.authorization import AuthenticatedPrincipal
from app.modules.admin.api_ad53_get_ai_instruction_execution import query
from app.modules.admin.shared import _resource_not_found, get_global_admin


# Trả trạng thái execution/outbox thật và thể hiện worker chưa được tích hợp.
def get_ai_instruction_execution(
    instruction_id: Annotated[UUID, Path(alias="instructionId")],
    request: Request,
    principal: Annotated[AuthenticatedPrincipal, Depends(get_global_admin)],
    db: Annotated[Session, Depends(get_db)],
) -> ApiResponse | JSONResponse:
    settings: Settings = request.app.state.settings
    execution = query_one(db, query.SQL_EXECUTION, {"instruction_id": instruction_id})
    if execution is None:
        return _resource_not_found(settings)
    return success_response(data=execution, settings=settings)
