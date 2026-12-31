"""Điều phối API nghiệp vụ Sale."""

from typing import Annotated
from uuid import UUID

from fastapi import Depends, Path, Request
from fastapi.responses import JSONResponse
from sqlalchemy.orm import Session

from app.core.database import get_db, query_one
from app.core.responses import ApiResponse, success_response
from app.modules.sale.api_sl30_get_sale_project_request import query
from app.modules.sale.read_views import _not_found
from app.modules.sale.shared import _owner_details
from app.utils.authorization import AuthenticatedPrincipal, get_active_sale


# Xem chi tiết ProjectRequest được tạo trong phạm vi Sale hiện tại.
def get_sale_project_request(
    request_id: Annotated[UUID, Path(alias="requestId")],
    request: Request,
    principal: Annotated[AuthenticatedPrincipal, Depends(get_active_sale)],
    db: Annotated[Session, Depends(get_db)],
) -> ApiResponse | JSONResponse:
    settings = request.app.state.settings
    row = query_one(
        db,
        query.SQL_01,
        {"request_id": request_id, "sale_id": principal.user_id},
    )
    if row is None:
        return _not_found(settings)
    details = row.pop("ownerDetailsRaw")
    row["ownerDetails"] = _owner_details(details if isinstance(details, dict) else None)
    row["customerProjectLink"] = query_one(
        db,
        query.SQL_02,
        {"project_id": row["projectId"]},
    )
    row["activeTechnician"] = query_one(
        db,
        query.SQL_03,
        {"request_id": request_id},
    )
    return success_response(data=row, settings=settings)
