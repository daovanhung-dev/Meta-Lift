"""Điều phối API trao đổi theo hồ sơ."""

from typing import Annotated

from fastapi import Depends, Header, Request
from sqlalchemy.orm import Session

from app.core.database import get_db
from app.core.responses import ApiResponse, success_response
from app.modules.chat.models import Message
from app.modules.chat.shared import guest_context, send

Database = Annotated[Session, Depends(get_db)]
Invite = Annotated[str, Header(alias="X-Chat-Invite", min_length=32, max_length=100)]


# Gửi tin nhắn của khách mời đến Sale phụ trách.
def guest_send(payload: Message, request: Request, db: Database, code: Invite) -> ApiResponse:
    row = guest_context(db, code)
    data = send(db, row["lead"], None, row["sale"], payload)
    db.commit()
    return success_response(data=data, settings=request.app.state.settings)
