"""View điều phối API liệt kê phiên chat AI của Admin."""

from typing import Annotated

from fastapi import Depends, Request
from sqlalchemy.orm import Session

from app.core.database import get_db, query_many
from app.core.responses import ApiResponse, success_response
from app.modules.admin.api_ad58_list_ai_chat_sessions import query
from app.modules.admin.shared import get_global_admin
from app.utils.authorization import AuthenticatedPrincipal


# Trả danh sách các phiên trò chuyện AI gần nhất của Admin toàn cục hiện tại.
def list_ai_chat_sessions(
    request: Request,
    principal: Annotated[AuthenticatedPrincipal, Depends(get_global_admin)],
    db: Annotated[Session, Depends(get_db)],
) -> ApiResponse:
    rows = query_many(db, query.SQL_LIST_SESSIONS, {"admin_id": principal.user_id})
    return success_response(
        message="Lấy danh sách phiên chat AI thành công.",
        data=rows,
        settings=request.app.state.settings,
    )
