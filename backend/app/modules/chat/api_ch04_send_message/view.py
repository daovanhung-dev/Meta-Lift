"""Điều phối API trao đổi theo hồ sơ."""

from typing import Annotated
from uuid import UUID

from fastapi import Depends, Request
from sqlalchemy.orm import Session

from app.core.database import get_db
from app.core.responses import ApiResponse, success_response
from app.modules.chat.models import Message
from app.modules.chat.shared import authorize, send
from app.utils.authorization import (
    AuthenticatedPrincipal,
    get_active_media_user,
)

Database = Annotated[Session, Depends(get_db)]
User = Annotated[AuthenticatedPrincipal, Depends(get_active_media_user)]


# Gửi tin nhắn với mã chống trùng của người gửi.
def post_message(
    lead_id: UUID, payload: Message, request: Request, db: Database, user: User
) -> ApiResponse:
    authorize(db, lead_id, user, payload.recipientId)
    data = send(db, lead_id, user.user_id, payload.recipientId, payload)
    db.commit()
    return success_response(data=data, settings=request.app.state.settings)
