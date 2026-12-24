"""View điều phối API AD35."""

from typing import Annotated
from uuid import UUID

from fastapi import Depends, Path, Request
from fastapi.responses import JSONResponse
from sqlalchemy.orm import Session

from app.core.config import Settings
from app.core.database import execute_query, get_db, query_one
from app.core.responses import ApiResponse, success_response
from app.core.security.authorization import AuthenticatedPrincipal
from app.modules.admin.api_ad35_get_communication import query
from app.modules.admin.shared import _resource_not_found, get_global_admin


# Trả nội dung/bằng chứng nhạy cảm chỉ cho Admin GLOBAL và audit lần đọc.
def get_communication(
    communication_id: Annotated[UUID, Path(alias="communicationId")],
    request: Request,
    principal: Annotated[AuthenticatedPrincipal, Depends(get_global_admin)],
    db: Annotated[Session, Depends(get_db)],
) -> ApiResponse | JSONResponse:
    settings: Settings = request.app.state.settings
    detail = query_one(db, query.SQL_DETAIL, {"communication_id": communication_id})
    if detail is None:
        return _resource_not_found(settings)
    execute_query(
        db,
        query.SQL_AUDIT_READ,
        {"actor_id": principal.user_id, "communication_id": communication_id},
    )
    db.commit()
    return success_response(data=detail, settings=settings)
