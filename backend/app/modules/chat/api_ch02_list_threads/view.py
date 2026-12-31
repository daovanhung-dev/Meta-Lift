"""Điều phối API trao đổi theo hồ sơ."""

from typing import Annotated

from fastapi import Depends, Request
from sqlalchemy.orm import Session

from app.core.database import get_db, query_many
from app.core.responses import ApiResponse, success_response
from app.modules.chat.api_ch02_list_threads import query
from app.modules.chat.shared import participants
from app.utils.authorization import (
    AuthenticatedPrincipal,
    get_active_media_user,
)

Database = Annotated[Session, Depends(get_db)]
User = Annotated[AuthenticatedPrincipal, Depends(get_active_media_user)]


# Liệt kê hội thoại mà người dùng còn quyền truy cập.
def threads(request: Request, db: Database, user: User) -> ApiResponse:
    rows = query_many(
        db,
        query.LIST_THREADS,
        {"admin": user.role == "ADMIN", "actor": user.user_id},
    )
    result = []
    for row in rows:
        members = participants(db, row["leadId"])
        if not any(m["id"] == user.user_id for m in members):
            continue
        peers = [m for m in members if m["id"] != user.user_id]
        if user.role == "SALE" and not row["projectId"]:
            peers.append({"id": None, "displayName": row["name"], "role": "GUEST"})
        result.append({**row, "peers": peers})
    return success_response(data=result, settings=request.app.state.settings)
