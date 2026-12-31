"""View điều phối API đọc lịch sử tin nhắn trong một phiên chat AI."""

from typing import Annotated
from uuid import UUID

from fastapi import Depends, Path, Request
from fastapi.responses import JSONResponse
from sqlalchemy.orm import Session

from app.core.database import get_db, query_many, query_one
from app.core.responses import ApiResponse, success_response
from app.modules.admin.api_ad59_get_ai_chat_messages import query
from app.modules.admin.shared import _resource_not_found, get_global_admin
from app.utils.authorization import AuthenticatedPrincipal


# Trả thông tin phiên chat và toàn bộ tin nhắn thuộc phạm vi Admin hiện tại.
def get_ai_chat_messages(
    session_id: Annotated[UUID, Path(alias="sessionId")],
    request: Request,
    principal: Annotated[AuthenticatedPrincipal, Depends(get_global_admin)],
    db: Annotated[Session, Depends(get_db)],
) -> ApiResponse | JSONResponse:
    settings = request.app.state.settings
    session = query_one(
        db,
        query.SQL_FIND_SESSION,
        {"session_id": session_id, "admin_id": principal.user_id},
    )
    if session is None:
        return _resource_not_found(settings)
    messages = query_many(db, query.SQL_LIST_MESSAGES, {"session_id": session_id})
    return success_response(
        message="Tải lịch sử chat AI thành công.",
        data={"session": session, "messages": messages},
        settings=settings,
    )
