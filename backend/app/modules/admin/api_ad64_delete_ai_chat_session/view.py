"""View điều phối API xóa một phiên trò chuyện AI của Admin."""

from typing import Annotated
from uuid import UUID

from fastapi import Depends, Path, Request
from fastapi.responses import JSONResponse
from sqlalchemy.orm import Session

from app.core.database import get_db, query_one
from app.core.responses import ApiResponse, success_response
from app.modules.admin.api_ad64_delete_ai_chat_session import query
from app.modules.admin.shared import _audit, _resource_not_found, get_global_admin
from app.utils.authorization import AuthenticatedPrincipal


# Xóa phiên trò chuyện AI và toàn bộ tin nhắn bên trong (chỉ Admin sở hữu).
def delete_ai_chat_session(
    session_id: Annotated[UUID, Path(alias="sessionId")],
    request: Request,
    principal: Annotated[AuthenticatedPrincipal, Depends(get_global_admin)],
    db: Annotated[Session, Depends(get_db)],
) -> ApiResponse | JSONResponse:
    settings = request.app.state.settings
    deleted = query_one(
        db,
        query.SQL_DELETE_SESSION,
        {"session_id": session_id, "admin_id": principal.user_id},
    )
    if deleted is None:
        db.rollback()
        return _resource_not_found(settings)
    _audit(
        db,
        actor_id=principal.user_id,
        action="AI_CHAT_SESSION_DELETED",
        entity_type="AI_CHAT_SESSION",
        entity_id=session_id,
        reason=str(deleted["title"]),
    )
    db.commit()
    return success_response(
        message="Đã xóa phiên trò chuyện AI.",
        data={"sessionId": deleted["sessionId"], "deleted": True},
        settings=settings,
    )
