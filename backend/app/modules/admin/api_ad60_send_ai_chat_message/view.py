"""View điều phối API gửi câu hỏi chat cho AI chỉ đọc database."""

import json
import logging
from typing import Annotated

from fastapi import Depends, Request
from fastapi.responses import JSONResponse
from sqlalchemy.orm import Session

from app.core.database import execute_query, get_db, query_many, query_one
from app.core.responses import ApiResponse, success_response
from app.modules.admin.ai_chat_reader import (
    build_fallback_summary,
    build_system_prompt,
    ensure_polite_boss_tone,
    notify_global_admins,
    read_readonly_snapshot,
    select_domains_for_question,
)
from app.modules.admin.api_ad60_send_ai_chat_message import query
from app.modules.admin.api_ad60_send_ai_chat_message.models import SendAiChatMessageRequest
from app.modules.admin.shared import _resource_not_found, get_global_admin
from app.service.ollama import chat_reply
from app.utils.authorization import AuthenticatedPrincipal


# Đọc dữ liệu chỉ đọc, hỏi Ollama sinh trả lời và gửi thông báo Admin khi cần.
def send_ai_chat_message(
    payload: SendAiChatMessageRequest,
    request: Request,
    principal: Annotated[AuthenticatedPrincipal, Depends(get_global_admin)],
    db: Annotated[Session, Depends(get_db)],
) -> ApiResponse | JSONResponse:
    settings = request.app.state.settings
    session_id = payload.session_id
    history_rows: list[dict[str, object]] = []
    if session_id is not None:
        existing = query_one(
            db,
            query.SQL_FIND_SESSION,
            {"session_id": session_id, "admin_id": principal.user_id},
        )
        if existing is None:
            return _resource_not_found(settings)
        history_rows = list(
            reversed(query_many(db, query.SQL_RECENT_HISTORY, {"session_id": session_id}))
        )

    # 1. Đọc snapshot dữ liệu thực tế trong transaction READ ONLY.
    domains = select_domains_for_question(payload.message)
    snapshot, data_sources, alerts = read_readonly_snapshot(db, domains)

    # 2. Gọi Ollama local sinh câu trả lời tiếng Việt (fallback an toàn nếu lỗi/timeout).
    history_messages = [
        {
            "role": "user" if row["sender"] == "ADMIN" else "assistant",
            "content": str(row["content"])[:800],
        }
        for row in history_rows
    ]
    history_messages.append({"role": "user", "content": payload.message})
    used_fallback = False
    try:
        raw_reply = chat_reply(
            settings,
            build_system_prompt(snapshot, question=payload.message),
            history_messages,
        )
        assistant_content = ensure_polite_boss_tone(
            raw_reply,
            snapshot,
            alerts,
            question=payload.message,
        )
    except Exception as exc:
        logging.warning("Ollama chat fallback (%s)", type(exc).__name__)
        assistant_content = build_fallback_summary(snapshot, alerts, question=payload.message)
        used_fallback = True

    # 3. Lưu phiên và cặp tin nhắn vào database trong transaction ghi riêng.
    if session_id is None:
        title = payload.message.strip().splitlines()[0][:80]
        created_session = query_one(
            db,
            query.SQL_CREATE_SESSION,
            {"admin_id": principal.user_id, "title": title},
        )
        if created_session is None:
            raise RuntimeError("Không tạo được phiên chat AI.")
        session_id = created_session["id"]
    else:
        execute_query(db, query.SQL_TOUCH_SESSION, {"session_id": session_id})

    user_msg = query_one(
        db,
        query.SQL_INSERT_MESSAGE,
        {
            "session_id": session_id,
            "sender": "ADMIN",
            "content": payload.message,
            "data_sources": "[]",
            "alerts": "[]",
            "notified_admins": False,
        },
    )
    should_notify = payload.notify_admins or any(
        alert.get("severity") in {"warning", "error"} for alert in alerts
    )
    assistant_msg = query_one(
        db,
        query.SQL_INSERT_MESSAGE,
        {
            "session_id": session_id,
            "sender": "ASSISTANT",
            "content": assistant_content,
            "data_sources": json.dumps(data_sources, ensure_ascii=False),
            "alerts": json.dumps(alerts, ensure_ascii=False),
            "notified_admins": should_notify,
        },
    )
    notified_count = 0
    if should_notify and assistant_msg is not None:
        first_line = assistant_content.splitlines()[0][:200]
        summary_line = (
            f"Dạ thưa Sếp ({len(alerts)} mục cần lưu tâm): {first_line}"
            if alerts
            else f"Dạ thưa Sếp, báo cáo mới từ Trợ lý AI: {first_line}"
        )
        notified_count = notify_global_admins(
            db,
            session_id=session_id,
            actor_id=principal.user_id,
            actor_role=principal.role,
            message=summary_line,
            action="AI_CHAT_AUTO_REPORT_SENT"
            if not payload.notify_admins
            else "AI_CHAT_REPORT_SENT",
        )
    db.commit()
    return success_response(
        message="Trợ lý AI đã phản hồi từ dữ liệu chỉ đọc.",
        data={
            "sessionId": session_id,
            "userMessage": user_msg,
            "assistantMessage": assistant_msg,
            "usedFallback": used_fallback,
            "notifiedAdminsCount": notified_count,
        },
        settings=settings,
    )
