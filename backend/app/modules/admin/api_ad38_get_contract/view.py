"""View điều phối API AD38."""

from typing import Annotated
from uuid import UUID

from fastapi import Depends, Path, Request
from fastapi.responses import JSONResponse
from sqlalchemy.orm import Session

from app.core.config import Settings
from app.core.database import execute_query, get_db, query_one
from app.core.responses import ApiResponse, success_response
from app.core.security.authorization import AuthenticatedPrincipal
from app.modules.admin.api_ad38_get_contract import query
from app.modules.admin.shared import _resource_not_found, get_global_admin


# Trả hồ sơ ký và bằng chứng metadata, đồng thời ghi audit truy cập PII.
def get_contract(
    contract_id: Annotated[UUID, Path(alias="contractId")],
    request: Request,
    principal: Annotated[AuthenticatedPrincipal, Depends(get_global_admin)],
    db: Annotated[Session, Depends(get_db)],
) -> ApiResponse | JSONResponse:
    settings: Settings = request.app.state.settings
    detail = query_one(db, query.SQL_DETAIL, {"contract_id": contract_id})
    if detail is None:
        return _resource_not_found(settings)
    execute_query(
        db,
        query.SQL_AUDIT_READ,
        {"actor_id": principal.user_id, "contract_id": contract_id},
    )
    db.commit()
    return success_response(data=detail, settings=settings)
