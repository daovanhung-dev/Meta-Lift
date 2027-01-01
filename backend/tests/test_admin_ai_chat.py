"""Kiểm thử chức năng Chat AI chỉ đọc database, streaming SSE và quản lý phiên."""

import json
import os
from collections.abc import Iterator
from uuid import uuid4

import pytest
from fastapi.testclient import TestClient
from sqlalchemy import text
from sqlalchemy.exc import InternalError

from app.core.config import Settings
from app.core.database import build_engine, build_session_factory
from app.core.security.password import hash_password
from app.main import create_app
from app.modules.admin.ai_chat_reader import (
    build_alerts,
    build_fallback_summary,
    build_structured_payload,
    build_system_prompt,
    classify_question_intent,
    detect_boss_emotion,
    ensure_polite_boss_tone,
    extract_search_term,
    sanitize_vietnamese_pronouns,
    select_domains_for_question,
)
from app.modules.admin.ai_chat_reader_query import SET_READ_ONLY
from app.service.ollama import _ThinkStreamFilter


# Đảm bảo phân loại câu hỏi chọn đúng nhóm truy vấn chỉ đọc và nhận diện câu xã giao.
def test_select_domains_and_intent_classification() -> None:
    assert select_domains_for_question("Tình hình doanh thu hợp đồng tháng này") == [
        "overview",
        "finance",
    ]
    domains = select_domains_for_question("Có lịch bảo trì nào quá hạn và dự án đang chạy?")
    assert "overview" in domains
    assert "maintenance" in domains
    assert "projects" in domains

    intent_hi, domains_hi = classify_question_intent("helllo")
    assert intent_hi == "greeting_smalltalk"
    assert domains_hi == []

    intent_sing, domains_sing = classify_question_intent("hát đi")
    assert intent_sing == "greeting_smalltalk"
    assert domains_sing == []

    intent_search, domains_search = classify_question_intent("Tìm khách hàng Nguyễn Minh")
    assert intent_search == "entity_lookup"
    assert "search" in domains_search
    assert extract_search_term("Tìm khách hàng Nguyễn Minh") == "Nguyễn Minh"
    assert extract_search_term("Tra cứu 0901234567") == "0901234567"

    intent_scope, domains_scope = classify_question_intent("Xem chi tiết", scope="finance")
    assert intent_scope != "greeting_smalltalk"
    assert "finance" in domains_scope


# Đảm bảo build_alerts, deep-link route và payload cấu trúc phản ánh đúng số liệu tồn đọng.
def test_build_alerts_structured_payload_and_fallback_summary() -> None:
    snapshot = {
        "overview": {
            "active_admins": 1,
            "active_sales": 2,
            "active_technicians": 3,
            "active_customers": 4,
            "total_leads": 5,
            "unassigned_leads": 2,
            "pending_registrations": 1,
            "pending_contract_requests": 0,
            "pending_location_reviews": 1,
            "pending_schedule_changes": 0,
            "signed_contracts": 3,
            "active_projects": 2,
            "completed_projects": 1,
            "upcoming_maintenance_7d": 1,
            "overdue_maintenance": 2,
            "open_issues": 1,
            "overdue_issues": 1,
            "pending_quotations": 1,
        }
    }
    alerts = build_alerts(snapshot["overview"])
    codes = {item["code"] for item in alerts}
    assert {
        "pending_registrations",
        "unassigned_leads",
        "pending_location_reviews",
        "overdue_maintenance",
        "overdue_issues",
        "pending_quotations",
    } <= codes
    gps_alert = next(item for item in alerts if item["code"] == "pending_location_reviews")
    assert gps_alert["route"] == "/admin/location-reviews"

    metrics, action_links, follow_ups = build_structured_payload(
        snapshot,
        alerts,
        intent="daily_briefing",
        domains=["overview", "leads", "projects", "maintenance"],
        question="Tổng quan hôm nay",
    )
    assert len(metrics) == 4
    assert action_links
    assert len(follow_ups) == 3

    summary = build_fallback_summary(snapshot, alerts, intent="daily_briefing")
    assert summary.startswith("Dạ thưa Sếp")
    assert "Lịch bảo trì quá hạn: **2**" in summary
    assert "Khách tự đăng ký chờ duyệt: **1**" in summary
    assert "?" in summary.splitlines()[-1]

    casual_metrics, casual_links, casual_follow_ups = build_structured_payload(
        {},
        [],
        intent="greeting_smalltalk",
        domains=[],
        question="helllo",
    )
    assert casual_metrics == []
    assert casual_links == []
    assert len(casual_follow_ups) == 3


# Đảm bảo prompt, chuẩn hóa đại từ em/Sếp và bộ lọc <think> streaming hoạt động đúng.
def test_ai_persona_pronouns_and_think_stream_filter() -> None:
    assert detect_boss_emotion("Hôm nay nhiều việc quá hạn mệt và bực quá em ơi") == "stressed"
    assert detect_boss_emotion("Tuyệt vời, cảm ơn em nhiều nhé") == "happy"
    assert detect_boss_emotion("Báo cáo tiến độ dự án hôm nay") == "neutral"

    assert (
        sanitize_vietnamese_pronouns("Tôi rất vui được gặp gỡ bạn, tôi có thể giúp bạn.")
        == "em rất vui được gặp gỡ Sếp, em có thể giúp Sếp."
    )

    snapshot = {"overview": {"active_projects": 1, "overdue_maintenance": 0}}
    prompt_stressed = build_system_prompt(
        snapshot,
        question="Hôm nay áp lực quá em ơi",
        intent="daily_briefing",
    )
    assert "Dạ thưa Sếp" in prompt_stressed
    assert "em" in prompt_stressed
    assert "đồng cảm" in prompt_stressed.lower()

    prompt_hi = build_system_prompt({}, question="helllo", intent="greeting_smalltalk")
    assert "KHÔNG liệt kê số liệu DB" in prompt_hi

    stressed_fallback = build_fallback_summary(
        snapshot,
        [],
        question="Sao nhiều việc chậm quá, lo lắng quá",
        intent="daily_briefing",
    )
    assert stressed_fallback.startswith("Dạ xin thưa Sếp")
    assert "lo lắng" in stressed_fallback
    assert "?" in stressed_fallback.splitlines()[-1]

    normalized = ensure_polite_boss_tone(
        "Hiện có 1 dự án đang chạy.",
        snapshot,
        [],
        question="Tổng quan dự án",
    )
    assert normalized.startswith("Dạ thưa Sếp")
    assert "?" in normalized.splitlines()[-1]

    cjk_safe = ensure_polite_boss_tone("请提供更多信息", snapshot, [], question="Báo cáo")
    assert cjk_safe.startswith("Dạ thưa Sếp")
    assert "请" not in cjk_safe

    think_filter = _ThinkStreamFilter()
    out = (
        think_filter.feed("Dạ <thi")
        + think_filter.feed("nk>nội bộ</thi")
        + think_filter.feed("nk>thưa Sếp ạ.")
        + think_filter.flush()
    )
    assert out == "Dạ thưa Sếp ạ."


# Đảm bảo toàn bộ route chat AI AD58-AD65 yêu cầu xác thực hợp lệ.
def test_ai_chat_routes_require_auth(client: TestClient) -> None:
    session_id = uuid4()
    assert client.get("/api/v1/admin/ai/chat/sessions").status_code == 401
    assert client.get(f"/api/v1/admin/ai/chat/sessions/{session_id}/messages").status_code == 401
    assert (
        client.post(
            "/api/v1/admin/ai/chat/sessions/messages",
            json={"message": "Xin chào"},
        ).status_code
        == 401
    )
    assert (
        client.post(
            "/api/v1/admin/ai/chat/sessions/messages/stream",
            json={"message": "Xin chào"},
        ).status_code
        == 401
    )
    assert client.post(f"/api/v1/admin/ai/chat/messages/{uuid4()}/notify").status_code == 401
    assert client.get("/api/v1/admin/ai/chat/briefing").status_code == 401
    assert (
        client.patch(
            f"/api/v1/admin/ai/chat/sessions/{session_id}",
            json={"title": "Tên mới"},
        ).status_code
        == 401
    )
    assert client.delete(f"/api/v1/admin/ai/chat/sessions/{session_id}").status_code == 401


# Kiểm thử DB thật: READ ONLY, không spam thông báo, SSE stream, rename/pin/delete và briefing.
@pytest.mark.skipif(not os.getenv("METALIFT_QA_DB"), reason="Cần PostgreSQL QA riêng")
def test_admin_ai_chat_readonly_streaming_and_crud_db(monkeypatch: pytest.MonkeyPatch) -> None:
    owner_url = os.environ["METALIFT_QA_DB"]
    app_url = os.getenv("METALIFT_QA_APP", owner_url)
    settings = Settings(
        database_url=app_url,
        jwt_secret_key="x" * 40,
        refresh_token_pepper="y" * 40,
    )
    owner_engine = build_engine(
        Settings(database_url=owner_url, jwt_secret_key="x" * 40, refresh_token_pepper="y" * 40)
    )
    owner_factory = build_session_factory(owner_engine)
    suffix = uuid4().hex[:8]
    admin_user = f"adm_ai_{suffix}"
    other_admin_user = f"adm_ai2_{suffix}"
    sale_user = f"sale_ai_{suffix}"
    password = "QaPassword@1234"

    with owner_factory.begin() as db:
        admin_id = db.execute(
            text(
                """INSERT INTO metalift.user_accounts
                   (username, display_name, role, password_hash, is_active, admin_scope)
                   VALUES (:u, 'Admin AI QA', 'ADMIN', :p, TRUE, 'GLOBAL') RETURNING id"""
            ),
            {"u": admin_user, "p": hash_password(password)},
        ).scalar_one()
        other_admin_id = db.execute(
            text(
                """INSERT INTO metalift.user_accounts
                   (username, display_name, role, password_hash, is_active, admin_scope)
                   VALUES (:u, 'Admin AI QA 2', 'ADMIN', :p, TRUE, 'GLOBAL') RETURNING id"""
            ),
            {"u": other_admin_user, "p": hash_password(password)},
        ).scalar_one()
        sale_id = db.execute(
            text(
                """INSERT INTO metalift.user_accounts
                   (username, display_name, role, password_hash, is_active)
                   VALUES (:u, 'Sale AI QA', 'SALE', :p, TRUE) RETURNING id"""
            ),
            {"u": sale_user, "p": hash_password(password)},
        ).scalar_one()

    # Xác nhận PostgreSQL từ chối ghi dữ liệu trong transaction READ ONLY.
    with owner_factory() as ro_db:
        ro_db.execute(text(SET_READ_ONLY))
        with pytest.raises(InternalError):
            ro_db.execute(
                text("UPDATE metalift.user_accounts SET display_name = 'hack' WHERE id = :id"),
                {"id": admin_id},
            )
        ro_db.rollback()

    captured_prompts: list[str] = []

    # Giả lập Ollama đồng bộ để kiểm chứng prompt không lộ trường nhạy cảm.
    def fake_chat_reply(
        _settings: Settings,
        system_prompt: str,
        _messages: list[dict[str, str]],
        **_kwargs: object,
    ) -> str:
        captured_prompts.append(system_prompt)
        return "Dạ thưa Sếp, hệ thống đang hoạt động bình thường ạ. Sếp cần xem gì thêm ạ?"

    # Giả lập Ollama stream SSE trả về 2 chunk văn bản tiếng Việt.
    def fake_stream_reply(
        _settings: Settings,
        system_prompt: str,
        _messages: list[dict[str, str]],
        **_kwargs: object,
    ) -> Iterator[str]:
        captured_prompts.append(system_prompt)
        yield "Dạ thưa Sếp, "
        yield "em đã tổng hợp nhanh báo cáo ạ. Sếp cần xem thêm mục nào ạ?"

    monkeypatch.setattr(
        "app.modules.admin.api_ad60_send_ai_chat_message.view.chat_reply",
        fake_chat_reply,
    )
    monkeypatch.setattr(
        "app.modules.admin.api_ad62_stream_ai_chat_message.view.stream_chat_reply",
        fake_stream_reply,
    )

    try:
        app = create_app(settings)
        with TestClient(app) as api:
            sale_token = api.post(
                "/api/v1/auth/login",
                json={"identifier": sale_user, "password": password},
            ).json()["data"]["accessToken"]
            assert (
                api.get(
                    "/api/v1/admin/ai/chat/sessions",
                    headers={"Authorization": f"Bearer {sale_token}"},
                ).status_code
                == 403
            )

            admin_token = api.post(
                "/api/v1/auth/login",
                json={"identifier": admin_user, "password": password},
            ).json()["data"]["accessToken"]
            other_token = api.post(
                "/api/v1/auth/login",
                json={"identifier": other_admin_user, "password": password},
            ).json()["data"]["accessToken"]
            headers = {"Authorization": f"Bearer {admin_token}"}
            other_headers = {"Authorization": f"Bearer {other_token}"}

            # Briefing AD65 trả KPI & gợi ý động mà không gọi Ollama.
            briefing = api.get("/api/v1/admin/ai/chat/briefing", headers=headers)
            assert briefing.status_code == 200, briefing.text
            assert len(briefing.json()["data"]["metrics"]) == 4

            # Chat thường KHÔNG tự spam thông báo Admin.
            sent = api.post(
                "/api/v1/admin/ai/chat/sessions/messages",
                json={"message": "Tổng quan nhân sự và dữ liệu hiện tại"},
                headers=headers,
            )
            assert sent.status_code == 200, sent.text
            data = sent.json()["data"]
            session_id = data["sessionId"]
            assistant_id = data["assistantMessage"]["messageId"]
            assert data["usedFallback"] is False
            assert data["notifiedAdminsCount"] == 0
            assert data["assistantMessage"]["notifiedAdmins"] is False
            assert captured_prompts
            assert "password_hash" not in captured_prompts[0]
            assert "token_hash" not in captured_prompts[0]

            # Streaming SSE AD62 phát đầy đủ status -> meta -> delta -> done.
            with api.stream(
                "POST",
                "/api/v1/admin/ai/chat/sessions/messages/stream",
                json={"message": "Báo cáo tổng quan hôm nay", "sessionId": session_id},
                headers=headers,
            ) as stream_resp:
                assert stream_resp.status_code == 200
                assert "text/event-stream" in stream_resp.headers["content-type"]
                events = [
                    json.loads(line[6:])
                    for line in stream_resp.iter_lines()
                    if line.startswith("data: ")
                ]
            event_names = [e["event"] for e in events]
            assert "meta" in event_names
            assert "delta" in event_names
            assert event_names[-1] == "done"

            # Admin chủ động bấm gửi thông báo (AD61).
            notified = api.post(
                f"/api/v1/admin/ai/chat/messages/{assistant_id}/notify",
                headers=headers,
            )
            assert notified.status_code == 200, notified.text
            assert notified.json()["data"]["notifiedAdmins"] is True

            # Admin khác không được phép sửa hoặc xóa phiên của người khác.
            assert (
                api.patch(
                    f"/api/v1/admin/ai/chat/sessions/{session_id}",
                    json={"title": "Bị chặn"},
                    headers=other_headers,
                ).status_code
                == 404
            )
            assert (
                api.delete(
                    f"/api/v1/admin/ai/chat/sessions/{session_id}",
                    headers=other_headers,
                ).status_code
                == 404
            )

            # Chủ sở hữu đổi tên và ghim phiên (AD63).
            updated = api.patch(
                f"/api/v1/admin/ai/chat/sessions/{session_id}",
                json={"title": "Báo cáo điều hành QA", "isPinned": True},
                headers=headers,
            )
            assert updated.status_code == 200, updated.text
            assert updated.json()["data"]["title"] == "Báo cáo điều hành QA"
            assert updated.json()["data"]["isPinned"] is True

            sessions = api.get("/api/v1/admin/ai/chat/sessions", headers=headers)
            assert sessions.status_code == 200
            matched = [item for item in sessions.json()["data"] if item["sessionId"] == session_id]
            assert matched and matched[0]["isPinned"] is True

            history = api.get(
                f"/api/v1/admin/ai/chat/sessions/{session_id}/messages",
                headers=headers,
            )
            assert history.status_code == 200
            assert len(history.json()["data"]["messages"]) == 4

            # Xóa phiên thành công (AD64).
            deleted = api.delete(
                f"/api/v1/admin/ai/chat/sessions/{session_id}",
                headers=headers,
            )
            assert deleted.status_code == 200, deleted.text
            assert deleted.json()["data"]["deleted"] is True

            # Xác nhận đã vào hộp thư Admin từ AD61.
            notices = api.get("/api/v1/admin/notifications", headers=headers)
            assert notices.status_code == 200
            assert any(
                item["kind"] == "AI_CHAT_REPORT" and item["relatedEntityId"] == session_id
                for item in notices.json()["data"]
            )
    finally:
        with owner_factory.begin() as db:
            db.execute(
                text("DELETE FROM metalift.ai_chat_sessions WHERE admin_id = ANY(:ids)"),
                {"ids": [admin_id, other_admin_id]},
            )
            db.execute(
                text("DELETE FROM metalift.audit_events WHERE actor_id = ANY(:ids)"),
                {"ids": [admin_id, other_admin_id]},
            )
            db.execute(
                text("DELETE FROM metalift.user_accounts WHERE id = ANY(:ids)"),
                {"ids": [admin_id, other_admin_id, sale_id]},
            )
        owner_engine.dispose()
