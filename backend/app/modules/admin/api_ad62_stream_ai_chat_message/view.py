"""View điều phối API streaming SSE gửi câu hỏi tới Trợ lý AI chỉ đọc database."""

import json
import logging
import time
from collections.abc import Iterator
from typing import Annotated, Any

from fastapi import Depends, Request
from fastapi.encoders import jsonable_encoder
from fastapi.responses import JSONResponse, StreamingResponse
from sqlalchemy.orm import Session

from app.core.database import get_db, query_many, query_one
from app.modules.admin.ai_chat_reader import (
    build_commentary_prompt,
    build_fallback_summary,
    build_structured_payload,
    build_system_prompt,
    build_verified_report_markdown,
    classify_question_intent,
    contains_cjk,
    ensure_polite_boss_tone,
    extract_search_term,
    normalize_commentary_text,
    normalize_scope,
    read_readonly_snapshot,
)
from app.modules.admin.api_ad60_send_ai_chat_message import query as ad60_query
from app.modules.admin.api_ad60_send_ai_chat_message.models import SendAiChatMessageRequest
from app.modules.admin.api_ad60_send_ai_chat_message.view import persist_ai_chat_turn
from app.modules.admin.shared import _resource_not_found, get_global_admin
from app.service.ollama import resolve_chat_model, stream_chat_reply
from app.utils.authorization import AuthenticatedPrincipal


# Đóng gói một sự kiện JSON theo chuẩn Server-Sent Events (SSE).
def _sse_line(payload: dict[str, Any]) -> str:
    encoded = json.dumps(jsonable_encoder(payload), ensure_ascii=False, separators=(",", ":"))
    return f"data: {encoded}\n\n"


# Mở luồng SSE: xuất số liệu chính xác tức thì từ DB, rồi stream nhận xét tiếng Việt từ Ollama.
def stream_ai_chat_message(
    payload: SendAiChatMessageRequest,
    request: Request,
    principal: Annotated[AuthenticatedPrincipal, Depends(get_global_admin)],
    db: Annotated[Session, Depends(get_db)],
) -> StreamingResponse | JSONResponse:
    settings = request.app.state.settings
    session_id = payload.session_id
    session_title: str | None = None
    history_rows: list[dict[str, object]] = []
    if session_id is not None:
        existing = query_one(
            db,
            ad60_query.SQL_FIND_SESSION,
            {"session_id": session_id, "admin_id": principal.user_id},
        )
        if existing is None:
            return _resource_not_found(settings)
        session_title = str(existing["title"])
        history_rows = list(
            reversed(query_many(db, ad60_query.SQL_RECENT_HISTORY, {"session_id": session_id}))
        )
        db.rollback()

    scope = normalize_scope(payload.scope)
    intent, domains = classify_question_intent(payload.message, scope=scope)
    search_term = extract_search_term(payload.message) if intent == "entity_lookup" else None
    model_name = resolve_chat_model(settings)
    history_messages = [
        {
            "role": "user" if row["sender"] == "ADMIN" else "assistant",
            "content": str(row["content"])[:400],
        }
        for row in history_rows[-4:]
    ]
    history_messages.append({"role": "user", "content": payload.message})

    # Phát sự kiện trạng thái, KPI, số liệu chính xác và từng mảnh nhận xét Ollama trực tiếp.
    def event_stream() -> Iterator[str]:
        started = time.monotonic()
        if intent == "greeting_smalltalk":
            yield _sse_line(
                {
                    "event": "status",
                    "stage": "thinking",
                    "label": "Em đang chuẩn bị lời đáp cho Sếp…",
                }
            )
            snapshot: dict[str, Any] = {}
            data_sources: list[str] = []
            alerts: list[dict[str, Any]] = []
        else:
            yield _sse_line(
                {
                    "event": "status",
                    "stage": "reading_db",
                    "label": "Em đang tra cứu dữ liệu chỉ đọc…",
                }
            )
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
        yield _sse_line(
            {
                "event": "meta",
                "intent": intent,
                "scope": scope,
                "dataSources": data_sources,
                "alerts": alerts,
                "metrics": metrics,
                "actionLinks": action_links,
                "followUps": follow_ups,
            }
        )

        used_fallback = False
        try:
            if intent == "greeting_smalltalk":
                system_prompt = build_system_prompt(
                    snapshot,
                    question=payload.message,
                    intent=intent,
                    alerts=alerts,
                    context_note=payload.context_note,
                )
                chunks: list[str] = []
                for chunk in stream_chat_reply(
                    settings,
                    system_prompt,
                    history_messages,
                    max_tokens=110,
                    timeout=20,
                ):
                    if contains_cjk(chunk):
                        raise ValueError("Ollama sinh ký tự ngoài tiếng Việt.")
                    chunks.append(chunk)
                    yield _sse_line({"event": "delta", "text": chunk})
                raw_joined = "".join(chunks)
                assistant_content = ensure_polite_boss_tone(
                    raw_joined,
                    snapshot,
                    alerts,
                    question=payload.message,
                    intent=intent,
                )
                if assistant_content != raw_joined:
                    yield _sse_line(
                        {
                            "event": "replace",
                            "content": assistant_content,
                            "usedFallback": False,
                        }
                    )
            else:
                # 1. Phát ngay bản báo cáo sự thật chính xác 100% từ PostgreSQL (~0.1s).
                verified_md = build_verified_report_markdown(
                    snapshot,
                    alerts,
                    question=payload.message,
                    intent=intent,
                    domains=domains,
                )
                heading = "\n\n### Nhận xét & Đề xuất\n"
                yield _sse_line({"event": "delta", "text": verified_md + heading})

                # 2. Stream nhanh 1-2 câu nhận xét điều hành lễ phép từ Ollama local.
                comm_sys, comm_user = build_commentary_prompt(
                    alerts,
                    payload.message,
                    context_note=payload.context_note,
                )
                comm_chunks: list[str] = []
                try:
                    for chunk in stream_chat_reply(
                        settings,
                        comm_sys,
                        [{"role": "user", "content": comm_user}],
                        max_tokens=90,
                        timeout=20,
                    ):
                        if contains_cjk(chunk):
                            raise ValueError("Ollama sinh ký tự ngoài tiếng Việt.")
                        comm_chunks.append(chunk)
                        yield _sse_line({"event": "delta", "text": chunk})
                    raw_comm = "".join(comm_chunks)
                    commentary = normalize_commentary_text(
                        raw_comm,
                        alerts,
                        question=payload.message,
                    )
                except Exception as exc:
                    logging.warning("Ollama commentary stream fallback (%s)", type(exc).__name__)
                    commentary = normalize_commentary_text(
                        "",
                        alerts,
                        question=payload.message,
                    )
                    used_fallback = True
                assistant_content = f"{verified_md}{heading}{commentary}"
                yield _sse_line(
                    {
                        "event": "replace",
                        "content": assistant_content,
                        "usedFallback": used_fallback,
                    }
                )
        except GeneratorExit:
            return
        except Exception as exc:
            logging.warning("Ollama stream fallback (%s)", type(exc).__name__)
            assistant_content = build_fallback_summary(
                snapshot,
                alerts,
                question=payload.message,
                intent=intent,
                domains=domains,
            )
            used_fallback = True
            yield _sse_line(
                {
                    "event": "replace",
                    "content": assistant_content,
                    "usedFallback": True,
                }
            )

        latency_ms = int((time.monotonic() - started) * 1000)
        meta_info: dict[str, Any] = {
            "intent": intent,
            "scope": scope,
            "model": model_name,
            "usedFallback": used_fallback,
            "latencyMs": latency_ms,
        }
        saved = persist_ai_chat_turn(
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
        yield _sse_line({"event": "done", **saved})

    return StreamingResponse(
        event_stream(),
        media_type="text/event-stream; charset=utf-8",
        headers={
            "Cache-Control": "no-cache, no-store",
            "X-Accel-Buffering": "no",
            "Connection": "keep-alive",
        },
    )
