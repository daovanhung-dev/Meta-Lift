"""Kiểm thử chức năng Chat AI chỉ đọc database và thông báo Admin."""

import json
import os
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
    build_system_prompt,
    detect_boss_emotion,
    ensure_polite_boss_tone,
    select_domains_for_question,
)
from app.modules.admin.ai_chat_reader_query import SET_READ_ONLY


# Đảm bảo phân loại câu hỏi chọn đúng nhóm truy vấn chỉ đọc và luôn kèm tổng quan.
def test_select_domains_for_question() -> None:
    assert select_domains_for_question("Tình hình doanh thu hợp đồng tháng này") == [
        "overview",
        "finance",
    ]
    domains = select_domains_for_question("Có lịch bảo trì nào quá hạn và dự án đang chạy?")
    assert "overview" in domains
    assert "maintenance" in domains
    assert "projects" in domains
    assert select_domains_for_question("Chào AI") == [
        "overview",
        "leads",
        "projects",
        "maintenance",
    ]


# Đảm bảo build_alerts và fallback summary phản ánh đúng số liệu tồn đọng.
def test_build_alerts_and_fallback_summary() -> None:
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
            "signed_contracts": 3,
            "active_projects": 2,
            "completed_projects": 1,
            "upcoming_maintenance_7d": 1,
            "overdue_maintenance": 2,
            "open_issues": 1,
            "overdue_issues": 1,
        }
    }
    alerts = build_alerts(snapshot["overview"])
    codes = {item["code"] for item in alerts}
    assert {
        "pending_registrations",
        "unassigned_leads",
        "overdue_maintenance",
        "overdue_issues",
    } <= codes
    summary = build_fallback_summary(snapshot, alerts)
    assert summary.startswith("Dạ thưa Sếp")
    assert "Lịch bảo trì quá hạn: 2" in summary
    assert "Khách tự đăng ký chờ duyệt: 1" in summary
    assert "?" in summary.splitlines()[-1]


# Đảm bảo prompt và giọng điệu AI lễ phép, tinh tế cảm xúc Sếp và luôn chủ động hỏi hỗ trợ thêm.
def test_ai_persona_prompt_emotion_and_polite_tone() -> None:
    assert detect_boss_emotion("Hôm nay nhiều việc quá hạn mệt và bực quá em ơi") == "stressed"
    assert detect_boss_emotion("Tuyệt vời, cảm ơn em nhiều nhé") == "happy"
    assert detect_boss_emotion("Báo cáo tiến độ dự án hôm nay") == "neutral"

    snapshot = {"overview": {"active_projects": 1, "overdue_maintenance": 0}}
    prompt_stressed = build_system_prompt(snapshot, question="Hôm nay áp lực quá em ơi")
    assert "Dạ thưa Sếp" in prompt_stressed
    assert "Dạ xin thưa Sếp" in prompt_stressed
    assert "cảm xúc" in prompt_stressed.lower()
    assert "đồng cảm" in prompt_stressed.lower()

    stressed_fallback = build_fallback_summary(
        snapshot, [], question="Sao nhiều việc chậm quá, lo lắng quá"
    )
    assert stressed_fallback.startswith("Dạ xin thưa Sếp")
    assert "lo lắng" in stressed_fallback
    assert "?" in stressed_fallback.splitlines()[-1]

    normalized = ensure_polite_boss_tone(
        "Hiện có 1 dự án đang chạy.", snapshot, [], question="Tổng quan dự án"
    )
    assert normalized.startswith("Dạ thưa Sếp")
    assert "?" in normalized.splitlines()[-1]

    cjk_safe = ensure_polite_boss_tone("请提供更多信息", snapshot, [], question="Báo cáo")
    assert cjk_safe.startswith("Dạ thưa Sếp")
    assert "请" not in cjk_safe


# Đảm bảo 4 route chat AI yêu cầu xác thực hợp lệ.
def test_ai_chat_routes_require_auth(client: TestClient) -> None:
    assert client.get("/api/v1/admin/ai/chat/sessions").status_code == 401
    assert client.get(f"/api/v1/admin/ai/chat/sessions/{uuid4()}/messages").status_code == 401
    assert (
        client.post(
            "/api/v1/admin/ai/chat/sessions/messages", json={"message": "Xin chào"}
        ).status_code
        == 401
    )
    assert client.post(f"/api/v1/admin/ai/chat/messages/{uuid4()}/notify").status_code == 401


# Kiểm thử DB thật: READ ONLY cưỡng chế, không lộ secret, chat fallback và gửi thông báo Admin.
@pytest.mark.skipif(not os.getenv("METALIFT_QA_DB"), reason="Cần PostgreSQL QA riêng")
def test_admin_ai_chat_readonly_and_notification_db(monkeypatch: pytest.MonkeyPatch) -> None:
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

    # Giả lập Ollama trả lời ngắn gọn để kiểm chứng prompt không chứa trường nhạy cảm.
    def fake_chat_reply(
        _settings: Settings,
        system_prompt: str,
        _messages: list[dict[str, str]],
    ) -> str:
        captured_prompts.append(system_prompt)
        return "Tóm tắt AI: hiện hệ thống đang hoạt động bình thường."

    monkeypatch.setattr(
        "app.modules.admin.api_ad60_send_ai_chat_message.view.chat_reply",
        fake_chat_reply,
    )

    try:
        app = create_app(settings)
        with TestClient(app) as api:
            sale_token = api.post(
                "/api/v1/auth/login",
                json={"identifier": sale_user, "password": password},
            ).json()["data"]["accessToken"]
            # Sale không được phép gọi Chat AI của Admin.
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
            headers = {"Authorization": f"Bearer {admin_token}"}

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
            assert captured_prompts
            assert "password_hash" not in captured_prompts[0]
            assert "token_hash" not in captured_prompts[0]
            assert "refresh_token" not in captured_prompts[0]

            # Gửi báo cáo AI thành thông báo cho toàn bộ Admin GLOBAL.
            notified = api.post(
                f"/api/v1/admin/ai/chat/messages/{assistant_id}/notify",
                headers=headers,
            )
            assert notified.status_code == 200, notified.text
            assert notified.json()["data"]["notifiedAdmins"] is True

            # Kiểm tra phiên và lịch sử tin nhắn đọc lại được.
            sessions = api.get("/api/v1/admin/ai/chat/sessions", headers=headers)
            assert sessions.status_code == 200
            assert any(item["sessionId"] == session_id for item in sessions.json()["data"])

            history = api.get(
                f"/api/v1/admin/ai/chat/sessions/{session_id}/messages",
                headers=headers,
            )
            assert history.status_code == 200
            assert len(history.json()["data"]["messages"]) == 2

            # Kiểm tra thông báo AI_CHAT_REPORT đã vào hộp thư Admin.
            notices = api.get("/api/v1/admin/notifications", headers=headers)
            assert notices.status_code == 200
            assert any(
                item["kind"] == "AI_CHAT_REPORT" and item["relatedEntityId"] == session_id
                for item in notices.json()["data"]
            )
            # Xác nhận JSON serialized sạch.
            assert json.dumps(data)
    finally:
        with owner_factory.begin() as db:
            db.execute(
                text("DELETE FROM metalift.ai_chat_sessions WHERE admin_id = :id"),
                {"id": admin_id},
            )
            db.execute(
                text("DELETE FROM metalift.user_accounts WHERE id = ANY(:ids)"),
                {"ids": [admin_id, sale_id]},
            )
        owner_engine.dispose()
