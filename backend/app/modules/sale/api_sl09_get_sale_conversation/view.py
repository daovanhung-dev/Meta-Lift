"""Điều phối API nghiệp vụ Sale."""

from typing import Annotated
from uuid import UUID

from fastapi import Depends, Path, Request
from fastapi.responses import JSONResponse
from sqlalchemy.orm import Session

from app.core.database import get_db, query_one
from app.core.responses import ApiResponse, success_response
from app.modules.sale.api_sl09_get_sale_conversation import query
from app.modules.sale.read_views import _not_found
from app.utils.authorization import AuthenticatedPrincipal, get_active_sale


# Đọc hội thoại đầy đủ sau khi xác nhận Lead cha thuộc Sale.
def get_sale_conversation(
    conversation_id: Annotated[UUID, Path(alias="conversationId")],
    request: Request,
    principal: Annotated[AuthenticatedPrincipal, Depends(get_active_sale)],
    db: Annotated[Session, Depends(get_db)],
) -> ApiResponse | JSONResponse:
    settings = request.app.state.settings
    row = query_one(
        db,
        query.SQL_01,
        {"conversation_id": conversation_id, "sale_id": principal.user_id},
    )
    if row is None:
        return _not_found(settings)
    return success_response(data=row, settings=settings)
