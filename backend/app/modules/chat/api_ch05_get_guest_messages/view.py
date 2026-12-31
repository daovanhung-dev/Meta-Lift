"""Điều phối API trao đổi theo hồ sơ."""

from typing import Annotated

from fastapi import Depends, Header, Request
from sqlalchemy.orm import Session

from app.core.database import get_db
from app.core.responses import ApiResponse, success_response
from app.modules.chat.shared import guest_context, history, mark_read

Database = Annotated[Session, Depends(get_db)]
Invite = Annotated[str, Header(alias="X-Chat-Invite", min_length=32, max_length=100)]


# Đọc lịch sử trao đổi của khách mời.
def guest_messages(
    request: Request, db: Database, code: Invite, before: int | None = None
) -> ApiResponse:
    row = guest_context(db, code)
    mark_read(db, row["lead"], None, row["sale"])
    db.commit()
    data = {"name": row["name"], "messages": history(db, row["lead"], None, row["sale"], before)}
    return success_response(data=data, settings=request.app.state.settings)
