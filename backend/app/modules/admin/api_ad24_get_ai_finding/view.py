"""View điều phối API 24 Admin."""

from typing import Annotated
from uuid import UUID

from fastapi import Depends, Path, Request
from fastapi.responses import JSONResponse
from sqlalchemy.orm import Session

from app.core.config import Settings
from app.core.database import get_db, query_one
from app.core.responses import ApiResponse, success_response
from app.core.security.authorization import AuthenticatedPrincipal
from app.modules.admin.api_ad24_get_ai_finding import query
from app.modules.admin.shared import (
    _resource_not_found,
    get_global_admin,
)


# Chuyển một AI finding thành resource theo contract Admin.
def _finding_resource(db: Session, finding_id: UUID) -> dict[str, object] | None:
    return query_one(
        db,
        query.SQL_001,
        {"id": finding_id},
    )


# Đọc một finding AI bằng định danh opaque.
def get_ai_finding(
    finding_id: Annotated[UUID, Path(alias="findingId")],
    request: Request,
    principal: Annotated[AuthenticatedPrincipal, Depends(get_global_admin)],
    db: Annotated[Session, Depends(get_db)],
) -> ApiResponse | JSONResponse:
    settings: Settings = request.app.state.settings
    finding = _finding_resource(db, finding_id)
    if finding is None:
        return _resource_not_found(settings)
    return success_response(data=finding, settings=settings)
