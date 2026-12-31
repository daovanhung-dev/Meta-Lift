"""Điều phối API trao đổi theo hồ sơ."""

from typing import Annotated
from uuid import UUID

from fastapi import Depends, Request
from sqlalchemy.orm import Session

from app.core.database import get_db
from app.core.responses import ApiResponse, success_response
from app.modules.chat.shared import authorize, history, mark_read
from app.utils.authorization import (
    AuthenticatedPrincipal,
    get_active_media_user,
)

Database = Annotated[Session, Depends(get_db)]
User = Annotated[AuthenticatedPrincipal, Depends(get_active_media_user)]


# Đọc lịch sử trao đổi của người dùng đã đăng nhập.
def messages(
    lead_id: UUID,
    request: Request,
    db: Database,
    user: User,
    peer: UUID | None = None,
    before: int | None = None,
) -> ApiResponse:
    authorize(db, lead_id, user, peer)
    mark_read(db, lead_id, user.user_id, peer)
    db.commit()
    data = history(db, lead_id, user.user_id, peer, before)
    return success_response(data=data, settings=request.app.state.settings)
