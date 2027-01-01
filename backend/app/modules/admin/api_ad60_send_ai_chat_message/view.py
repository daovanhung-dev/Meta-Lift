"""View điều phối API gửi câu hỏi chat đồng bộ cho AI chỉ đọc database."""

import json
import logging
import time
from typing import Annotated, Any
from uuid import UUID

from fastapi import Depends, Request
from fastapi.responses import JSONResponse
from sqlalchemy.orm import Session

from app.core.database import execute_query, get_db, query_many, query_one
from app.core.responses import ApiResponse, success_response
from app.modules.admin.ai_chat_reader import (
    build_commentary_prompt,
    build_fallback_summary,
    build_structured_payload,
    build_system_prompt,
    build_verified_report_markdown,
    classify_question_intent,
    ensure_polite_boss_tone,
    extract_search_term,
    normalize_commentary_text,
    normalize_scope,
    notify_global_admins,
    read_readonly_snapshot,
)
from app.modules.admin.api_ad60_send_ai_chat_message import query
from app.modules.admin.api_ad60_send_ai_chat_message.models import SendAiChatMessageRequest
from app.modules.admin.shared import _resource_not_found, get_global_admin
from app.service.ollama import chat_reply, resolve_chat_model
from app.utils.authorization import AuthenticatedPrincipal


# Lưu cặp tin nhắn người dùng/AI kèm payload cấu trúc và gửi thông báo khi Admin yêu cầu.
def persist_ai_chat_turn(
    db: Session,
    *,
    session_id: UUID | None,
    session_title: str | None,
    admin_id: UUID,
    actor_role: str,
    user_text: str,
    assistant_content: str,
    data_sources: list[str],
    alerts: list[dict[str, Any]],
    metrics: list[dict[str, Any]],
    action_links: list[dict[str, Any]],
    follow_ups: list[str],
    meta_info: dict[str, Any],
    notify_admins: bool,
    scope: str,
) -> dict[str, Any]:
    if session_id is None:
        title = (session_title or user_text.strip().splitlines()[0])[:80]
        created_session = query_one(
            db,
            query.SQL_CREATE_SESSION,
            {"admin_id": admin_id, "title": title},
        )
        if created_session is None:
            raise RuntimeError("Không tạo được phiên chat AI.")
        resolved_session_id: UUID = created_session["id"]
        resolved_title = str(created_session["title"])
    else:
        resolved_session_id = session_id
        resolved_title = session_title or ""
        execute_query(db, query.SQL_TOUCH_SESSION, {"session_id": resolved_session_id})

    user_meta = {"scope": scope} if scope != "all" else {}
    user_msg = query_one(
        db,
        query.SQL_INSERT_MESSAGE,
        {
            "session_id": resolved_session_id,
            "sender": "ADMIN",
            "content": user_text,
            "data_sources": "[]",
            "alerts": "[]",
            "metrics": "[]",
            "action_links": "[]",
            "follow_ups": "[]",
            "meta_info": json.dumps(user_meta, ensure_ascii=False),
            "notified_admins": False,
        },
    )
    should_notify = bool(notify_admins)
    assistant_msg = query_one(
        db,
        query.SQL_INSERT_MESSAGE,
        {
            "session_id": resolved_session_id,
            "sender": "ASSISTANT",
            "content": assistant_content,
            "data_sources": json.dumps(data_sources, ensure_ascii=False),
            "alerts": json.dumps(alerts, ensure_ascii=False),
            "metrics": json.dumps(metrics, ensure_ascii=False),
            "action_links": json.dumps(action_links, ensure_ascii=False),
            "follow_ups": json.dumps(follow_ups, ensure_ascii=False),
            "meta_info": json.dumps(meta_info, ensure_ascii=False),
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
            session_id=resolved_session_id,
            actor_id=admin_id,
            actor_role=actor_role,
            message=summary_line,
            action="AI_CHAT_REPORT_SENT",
        )
    db.commit()
    return {
        "sessionId": resolved_session_id,
        "sessionTitle": resolved_title,
        "userMessage": user_msg,
        "assistantMessage": assistant_msg,
        "usedFallback": bool(meta_info.get("usedFallback")),
        "notifiedAdminsCount": notified_count,
    }


# Đọc dữ liệu chỉ đọc, hỏi Ollama sinh trả lời và chỉ gửi thông báo Admin khi được yêu cầu.
def send_ai_chat_message(
    payload: SendAiChatMessageRequest,
    request: Request,
    principal: Annotated[AuthenticatedPrincipal, Depends(get_global_admin)],
    db: Annotated[Session, Depends(get_db)],
) -> ApiResponse | JSONResponse:
    started = time.monotonic()
    settings = request.app.state.settings
    session_id = payload.session_id
    session_title: str | None = None
    history_rows: list[dict[str, object]] = []
    if session_id is not None:
        existing = query_one(
            db,
            query.SQL_FIND_SESSION,
            {"session_id": session_id, "admin_id": principal.user_id},
        )
        if existing is None:
            return _resource_not_found(settings)
        session_title = str(existing["title"])
        history_rows = list(
            reversed(query_many(db, query.SQL_RECENT_HISTORY, {"session_id": session_id}))
        )

    scope = normalize_scope(payload.scope)
    intent, domains = classify_question_intent(payload.message, scope=scope)
    search_term = extract_search_term(payload.message) if intent == "entity_lookup" else None

    # 1. Đọc snapshot dữ liệu thực tế trong transaction READ ONLY (bỏ qua DB khi chào hỏi).
    snapshot, data_sources, alerts = read_readonly_snapshot(
        db,
        domains,
        search_term=search_term,
    )
    metrics, action_links, follow_ups = build_structured_payload(
        snapshot,
        alerts,
        intent=intent,
        domains=domains,
        question=payload.message,
    )

    # 2. Gọi Ollama local sinh câu trả lời tiếng Việt (fallback theo miền nếu lỗi/timeout).
    history_messages = [
        {
            "role": "user" if row["sender"] == "ADMIN" else "assistant",
            "content": str(row["content"])[:500],
        }
        for row in history_rows[-4:]
    ]
    history_messages.append({"role": "user", "content": payload.message})
    used_fallback = False
    model_name = resolve_chat_model(settings)
    if intent == "greeting_smalltalk":
        try:
            raw_reply = chat_reply(
                settings,
                build_system_prompt(
                    snapshot,
                    question=payload.message,
                    intent=intent,
                    alerts=alerts,
                    context_note=payload.context_note,
                ),
                history_messages,
                max_tokens=110,
            )
            assistant_content = ensure_polite_boss_tone(
                raw_reply,
                snapshot,
                alerts,
                question=payload.message,
                intent=intent,
            )
        except Exception as exc:
            logging.warning("Ollama chat fallback (%s)", type(exc).__name__)
            assistant_content = build_fallback_summary(
                snapshot,
                alerts,
                question=payload.message,
                intent=intent,
                domains=domains,
            )
            used_fallback = True
    else:
        # Số liệu lấy chính xác 100% từ PostgreSQL; Ollama chỉ sinh nhận xét điều hành ngắn gọn.
        verified_md = build_verified_report_markdown(
            snapshot,
            alerts,
            question=payload.message,
            intent=intent,
            domains=domains,
        )
        comm_sys, comm_user = build_commentary_prompt(
            alerts,
            payload.message,
            context_note=payload.context_note,
        )
        try:
            raw_commentary = chat_reply(
                settings,
                comm_sys,
                [{"role": "user", "content": comm_user}],
                max_tokens=90,
                timeout=20,
            )
            commentary = normalize_commentary_text(
                raw_commentary,
                alerts,
                question=payload.message,
            )
        except Exception as exc:
            logging.warning("Ollama commentary fallback (%s)", type(exc).__name__)
            commentary = normalize_commentary_text("", alerts, question=payload.message)
            used_fallback = True
        assistant_content = f"{verified_md}\n\n### Nhận xét & Đề xuất\n{commentary}"

    latency_ms = int((time.monotonic() - started) * 1000)
    meta_info: dict[str, Any] = {
        "intent": intent,
        "scope": scope,
        "model": model_name,
        "usedFallback": used_fallback,
        "latencyMs": latency_ms,
    }

    # 3. Lưu phiên và cặp tin nhắn vào database trong transaction ghi riêng.
    data = persist_ai_chat_turn(
        db,
        session_id=session_id,
        session_title=session_title,
        admin_id=principal.user_id,
        actor_role=principal.role,
        user_text=payload.message,
        assistant_content=assistant_content,
        data_sources=data_sources,
        alerts=alerts,
        metrics=metrics,
        action_links=action_links,
        follow_ups=follow_ups,
        meta_info=meta_info,
        notify_admins=payload.notify_admins,
        scope=scope,
    )
    return success_response(
        message="Trợ lý AI đã phản hồi từ dữ liệu chỉ đọc.",
        data=data,
        settings=settings,
    )
