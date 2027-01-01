"""View điều phối API đổi tên hoặc ghim phiên chat AI của Admin."""

from typing import Annotated
from uuid import UUID

from fastapi import Depends, Path, Request
from fastapi.responses import JSONResponse
from sqlalchemy.orm import Session

from app.core.database import get_db, query_one
from app.core.responses import ApiResponse, success_response
from app.modules.admin.api_ad63_update_ai_chat_session import query
from app.modules.admin.api_ad63_update_ai_chat_session.models import UpdateAiChatSessionRequest
from app.modules.admin.shared import _resource_not_found, get_global_admin
from app.utils.authorization import AuthenticatedPrincipal


# Cập nhật tiêu đề hoặc trạng thái ghim cho phiên chat của chính Admin hiện tại.
def update_ai_chat_session(
    session_id: Annotated[UUID, Path(alias="sessionId")],
    payload: UpdateAiChatSessionRequest,
    request: Request,
    principal: Annotated[AuthenticatedPrincipal, Depends(get_global_admin)],
    db: Annotated[Session, Depends(get_db)],
) -> ApiResponse | JSONResponse:
    settings = request.app.state.settings
    updated = query_one(
        db,
        query.SQL_UPDATE_SESSION,
        {
            "session_id": session_id,
            "admin_id": principal.user_id,
            "title": payload.title,
            "is_pinned": payload.is_pinned,
        },
    )
    if updated is None:
        db.rollback()
        return _resource_not_found(settings)
    db.commit()
    return success_response(
        message="Đã cập nhật phiên trò chuyện AI.",
        data=updated,
        settings=settings,
    )
