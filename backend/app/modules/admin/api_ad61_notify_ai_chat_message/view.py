"""View điều phối API gửi một báo cáo AI vào hộp thư thông báo Admin."""

from typing import Annotated
from uuid import UUID

from fastapi import Depends, Path, Request
from fastapi.responses import JSONResponse
from sqlalchemy.orm import Session

from app.core.database import execute_query, get_db, query_one
from app.core.responses import ApiResponse, success_response
from app.modules.admin.ai_chat_reader import notify_global_admins
from app.modules.admin.api_ad61_notify_ai_chat_message import query
from app.modules.admin.shared import _resource_not_found, get_global_admin
from app.utils.authorization import AuthenticatedPrincipal


# Chuyển một câu trả lời của AI thành thông báo cho toàn bộ Admin GLOBAL xem.
def notify_ai_chat_message(
    message_id: Annotated[UUID, Path(alias="messageId")],
    request: Request,
    principal: Annotated[AuthenticatedPrincipal, Depends(get_global_admin)],
    db: Annotated[Session, Depends(get_db)],
) -> ApiResponse | JSONResponse:
    settings = request.app.state.settings
    row = query_one(
        db,
        query.SQL_FIND_MESSAGE,
        {"message_id": message_id, "admin_id": principal.user_id},
    )
    if row is None:
        db.rollback()
        return _resource_not_found(settings)
    if row["notified_admins"] is True:
        db.rollback()
        return success_response(
            message="Báo cáo này đã được gửi thông báo trước đó.",
            data={"messageId": message_id, "notifiedAdmins": True, "recipients": 0},
            settings=settings,
        )
    snippet = str(row["content"]).strip().splitlines()[0][:240]
    recipients = notify_global_admins(
        db,
        session_id=row["session_id"],
        actor_id=principal.user_id,
        actor_role=principal.role,
        message=f"Báo cáo AI: {snippet}",
        action="AI_CHAT_NOTIFICATION_SENT",
    )
    execute_query(db, query.SQL_MARK_NOTIFIED, {"message_id": message_id})
    db.commit()
    return success_response(
        message="Đã gửi báo cáo AI vào thông báo Admin.",
        data={"messageId": message_id, "notifiedAdmins": True, "recipients": recipients},
        settings=settings,
    )
