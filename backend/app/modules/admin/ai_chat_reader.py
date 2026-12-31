"""Bộ đọc dữ liệu chỉ đọc (READ ONLY) và tạo báo cáo cho Trợ lý Chat AI của Admin."""

import json
from typing import Any
from uuid import UUID

from sqlalchemy.orm import Session

from app.core.database import execute_query, query_many, query_one
from app.modules.admin import ai_chat_reader_query as sql

# Ánh xạ nhãn tiếng Việt cho từng nhóm dữ liệu đã đọc để hiển thị rõ cho Admin.
_SOURCE_LABELS: dict[str, str] = {
    "overview": "Tổng quan hệ thống",
    "leads": "Lead & Đăng ký khách hàng",
    "sales": "Hiệu suất Sale",
    "projects": "Dự án & Quy trình QT-KT-01",
    "maintenance": "Lịch khảo sát & Bảo trì",
    "finance": "Hợp đồng & Đối soát thanh toán",
    "employees": "Nhân sự hệ thống",
}

_DOMAIN_KEYWORDS: tuple[tuple[str, tuple[str, ...]], ...] = (
    (
        "leads",
        (
            "lead",
            "khách hàng",
            "khach",
            "đăng ký",
            "dang ky",
            "data",
            "tiềm năng",
            "chưa phân công",
        ),
    ),
    ("sales", ("sale", "kinh doanh", "chăm sóc", "chốt", "hiệu suất", "tư vấn")),
    (
        "projects",
        (
            "dự án",
            "du an",
            "công trình",
            "cong trinh",
            "lắp đặt",
            "lap dat",
            "tiến độ",
            "phát sinh",
            "pit",
            "oh",
            "qt-kt",
        ),
    ),
    (
        "maintenance",
        (
            "bảo trì",
            "bao tri",
            "bảo hành",
            "khảo sát",
            "khao sat",
            "lịch",
            "lich",
            "quá hạn",
            "qua han",
            "gps",
            "bm-11",
        ),
    ),
    (
        "finance",
        (
            "tiền",
            "doanh thu",
            "hợp đồng",
            "hop dong",
            "báo giá",
            "bao gia",
            "thanh toán",
            "đối soát",
            "công nợ",
        ),
    ),
    ("employees", ("nhân sự", "nhan su", "nhân viên", "kỹ thuật", "ky thuat", "thợ", "admin")),
)


# Xác định nhóm truy vấn chỉ đọc phù hợp với nội dung câu hỏi tiếng Việt của Admin.
def select_domains_for_question(question: str) -> list[str]:
    lowered = question.casefold()
    selected = ["overview"]
    for domain, keywords in _DOMAIN_KEYWORDS:
        if any(keyword in lowered for keyword in keywords):
            selected.append(domain)
    if len(selected) == 1:
        selected.extend(["leads", "projects", "maintenance"])
    return selected


# Trích xuất danh sách cảnh báo vận hành tồn đọng từ snapshot tổng quan.
def build_alerts(overview: dict[str, Any]) -> list[dict[str, Any]]:
    checks = (
        ("pending_registrations", "Khách tự đăng ký chờ duyệt", "warning"),
        ("pending_contract_requests", "Yêu cầu duyệt hợp đồng đang chờ", "warning"),
        ("unassigned_leads", "Lead chưa phân công cho Sale", "info"),
        ("pending_location_reviews", "Check-in GPS chờ xét duyệt", "warning"),
        ("pending_schedule_changes", "Yêu cầu đổi/hủy lịch chờ duyệt", "warning"),
        ("overdue_maintenance", "Lịch bảo trì quá hạn", "error"),
        ("overdue_issues", "Phát sinh công trình quá hạn xử lý", "error"),
        ("waiting_ai_instructions", "Yêu cầu AI đang chờ chỉ thị", "info"),
    )
    alerts: list[dict[str, Any]] = []
    for key, label, severity in checks:
        count = int(overview.get(key) or 0)
        if count > 0:
            alerts.append({"code": key, "label": label, "count": count, "severity": severity})
    return alerts


# Mở transaction READ ONLY có timeout 3 giây để đọc snapshot an toàn cho AI.
def read_readonly_snapshot(
    db: Session,
    domains: list[str],
) -> tuple[dict[str, Any], list[str], list[dict[str, Any]]]:
    db.rollback()
    execute_query(db, sql.SET_READ_ONLY)
    execute_query(db, sql.SET_STATEMENT_TIMEOUT)
    snapshot: dict[str, Any] = {}
    sources: list[str] = []
    try:
        overview = query_one(db, sql.SQL_OVERVIEW) or {}
        snapshot["overview"] = overview
        sources.append(_SOURCE_LABELS["overview"])

        if "leads" in domains:
            snapshot["recentLeads"] = query_many(db, sql.SQL_LEADS_RECENT)
            snapshot["pendingRegistrations"] = query_many(db, sql.SQL_PENDING_REGISTRATIONS)
            sources.append(_SOURCE_LABELS["leads"])
        if "sales" in domains:
            snapshot["salesPerformance"] = query_many(db, sql.SQL_SALES_PERFORMANCE)
            sources.append(_SOURCE_LABELS["sales"])
        if "projects" in domains:
            snapshot["recentProjects"] = query_many(db, sql.SQL_PROJECTS_RECENT)
            sources.append(_SOURCE_LABELS["projects"])
        if "maintenance" in domains:
            snapshot["maintenanceSchedules"] = query_many(db, sql.SQL_SCHEDULES_AND_MAINTENANCE)
            sources.append(_SOURCE_LABELS["maintenance"])
        if "finance" in domains:
            snapshot["financeSummary"] = query_one(db, sql.SQL_FINANCE_SUMMARY) or {}
            sources.append(_SOURCE_LABELS["finance"])
        if "employees" in domains:
            snapshot["employees"] = query_many(db, sql.SQL_EMPLOYEES_SUMMARY)
            sources.append(_SOURCE_LABELS["employees"])
        alerts = build_alerts(overview)
    finally:
        # Kết thúc transaction chỉ đọc để các lệnh lưu hội thoại sau đó chạy trên transaction mới.
        db.rollback()
    return snapshot, sources, alerts


# Các từ khóa nhận diện nhanh sắc thái cảm xúc của Sếp để AI điều chỉnh giọng điệu phù hợp.
_STRESSED_KEYWORDS: tuple[str, ...] = (
    "bực",
    "tức",
    "mệt",
    "chán",
    "căng thẳng",
    "áp lực",
    "lo lắng",
    "sốt ruột",
    "khó chịu",
    "đau đầu",
    "thất vọng",
    "quá chậm",
    "sao lâu",
    "tệ quá",
    "phiền",
    "gấp",
    "khẩn",
    "quá hạn",
    "rối",
)

_HAPPY_KEYWORDS: tuple[str, ...] = (
    "cảm ơn",
    "cam on",
    "tuyệt vời",
    "tốt lắm",
    "rất tốt",
    "giỏi lắm",
    "hay lắm",
    "hài lòng",
    "vui quá",
    "xuất sắc",
    "ok lắm",
    "tuyệt",
)


# Nhận diện nhanh cảm xúc từ câu nhắn của Sếp để AI ứng xử tinh tế và đồng cảm.
def detect_boss_emotion(question: str) -> str:
    lowered = question.casefold()
    if any(keyword in lowered for keyword in _STRESSED_KEYWORDS):
        return "stressed"
    if any(keyword in lowered for keyword in _HAPPY_KEYWORDS):
        return "happy"
    return "neutral"


# Kiểm tra văn bản có chứa chữ Trung hoặc rỗng để tránh phản hồi lệch ngôn ngữ.
def _contains_cjk(text: str) -> bool:
    return any(
        "\u3400" <= char <= "\u4dbf" or "\u4e00" <= char <= "\u9fff" or "\uf900" <= char <= "\ufaff"
        for char in text
    )


# Chuẩn hóa câu trả lời từ Ollama để luôn xưng Dạ thưa Sếp, tinh tế và chủ động hỏi hỗ trợ thêm.
def ensure_polite_boss_tone(
    reply: str,
    snapshot: dict[str, Any],
    alerts: list[dict[str, Any]],
    question: str = "",
) -> str:
    cleaned = reply.strip()
    if not cleaned or _contains_cjk(cleaned):
        return build_fallback_summary(snapshot, alerts, question=question)
    lowered_head = cleaned[:40].casefold()
    emotion = detect_boss_emotion(question)
    if not lowered_head.startswith("dạ"):
        if emotion == "stressed":
            prefix = (
                "Dạ xin thưa Sếp, em rất hiểu Sếp đang lo lắng và bận tâm lúc này ạ. "
                "Em xin phép báo cáo ngay để Sếp dễ xử lý:\n\n"
            )
        elif emotion == "happy":
            prefix = (
                "Dạ em xin chân thành cảm ơn Sếp ạ! Em rất vui được đồng hành và hỗ trợ Sếp:\n\n"
            )
        else:
            prefix = "Dạ thưa Sếp, em xin phép báo cáo chi tiết để Sếp nắm rõ ạ:\n\n"
        cleaned = prefix + cleaned
    if "?" not in cleaned.splitlines()[-1]:
        cleaned = (
            cleaned.rstrip()
            + "\n\nDạ Sếp có muốn em tra cứu sâu thêm mục nào hoặc chuẩn bị gợi ý hướng xử lý "
            "tiếp theo để hỗ trợ Sếp ngay không ạ?"
        )
    return cleaned


# Tạo câu trả lời tiếng Việt lễ phép, tinh tế từ số liệu thực khi Ollama bận hoặc lỗi.
def build_fallback_summary(
    snapshot: dict[str, Any],
    alerts: list[dict[str, Any]],
    question: str = "",
) -> str:
    overview = snapshot.get("overview") or {}
    emotion = detect_boss_emotion(question)
    if emotion == "stressed":
        opening = (
            "Dạ xin thưa Sếp, em rất hiểu Sếp đang lo lắng và chịu nhiều áp lực lúc này ạ. "
            "Sếp cứ yên tâm để em tổng hợp nhanh, rõ ràng nhất từ cơ sở dữ liệu (chế độ chỉ đọc) "
            "để Sếp đỡ mất thời gian ạ:"
        )
    elif emotion == "happy":
        opening = (
            "Dạ em xin chân thành cảm ơn Sếp đã động viên ạ! Em rất vui được phục vụ và "
            "xin phép báo cáo nhanh số liệu hiện tại từ cơ sở dữ liệu (chế độ chỉ đọc) "
            "để Sếp xem qua ạ:"
        )
    else:
        opening = (
            "Dạ thưa Sếp, em xin phép tổng hợp nhanh tình hình hệ thống Meta Lift từ cơ sở dữ liệu "
            "(chế độ chỉ đọc) để Sếp nắm rõ ạ:"
        )
    lines = [
        opening,
        (
            f"- Nhân sự đang hoạt động: {overview.get('active_admins', 0)} Admin, "
            f"{overview.get('active_sales', 0)} Sale, "
            f"{overview.get('active_technicians', 0)} Kỹ thuật, "
            f"{overview.get('active_customers', 0)} Khách hàng."
        ),
        (
            f"- Lead: {overview.get('total_leads', 0)} tổng "
            f"({overview.get('unassigned_leads', 0)} chưa phân công), "
            f"{overview.get('pending_registrations', 0)} khách tự đăng ký chờ duyệt."
        ),
        (
            f"- Dự án & Hợp đồng: {overview.get('active_projects', 0)} đang chạy, "
            f"{overview.get('completed_projects', 0)} hoàn thành, "
            f"{overview.get('signed_contracts', 0)} hợp đồng đã ký, "
            f"{overview.get('pending_contract_requests', 0)} yêu cầu duyệt HĐ đang chờ."
        ),
        (
            f"- Lịch & Bảo trì: {overview.get('upcoming_maintenance_7d', 0)} lịch trong 7 ngày, "
            f"{overview.get('overdue_maintenance', 0)} quá hạn, "
            f"{overview.get('open_issues', 0)} phát sinh đang mở."
        ),
    ]
    if "financeSummary" in snapshot:
        fin = snapshot["financeSummary"] or {}
        lines.append(
            "- Tài chính (số liệu đối soát): "
            f"Tổng HĐ đã ký {int(fin.get('total_signed_amount') or 0):,} VND, "
            f"đã ghi nhận {int(fin.get('total_recorded_amount') or 0):,} VND, "
            f"Kế toán xác nhận {int(fin.get('total_confirmed_amount') or 0):,} VND.".replace(
                ",", "."
            )
        )
    if alerts:
        lines.append("")
        lines.append("Dạ có một số điểm cần Sếp ưu tiên lưu tâm ạ:")
        for alert in alerts:
            lines.append(f"- {alert['label']}: {alert['count']}")
        lines.append("")
        lines.append(
            "Dạ em xin gợi ý Sếp có thể kiểm tra trước các mục cảnh báo đỏ/vàng ở trên "
            "để xử lý kịp thời ạ. Sếp có muốn em soi chi tiết từng mục, kiểm tra hiệu suất Sale "
            "hay xem danh sách công trình để hỗ trợ Sếp ngay không ạ?"
        )
    else:
        lines.append("")
        lines.append(
            "Dạ thật vui báo cáo Sếp: hiện hệ thống đang vận hành rất ổn định, chưa có mục "
            "tồn đọng hay cảnh báo quá hạn nào ạ!"
        )
        lines.append(
            "Dạ Sếp có muốn em kiểm tra thêm báo cáo doanh thu, tiến độ dự án hay hiệu suất "
            "chăm sóc của đội Sale để hỗ trợ Sếp thêm không ạ?"
        )
    return "\n".join(lines)


# Xây dựng system prompt huấn luyện AI lễ phép, tinh tế cảm xúc Sếp và chủ động hỗ trợ.
def build_system_prompt(snapshot: dict[str, Any], question: str = "") -> str:
    encoded = json.dumps(snapshot, ensure_ascii=False, separators=(",", ":"), default=str)
    emotion = detect_boss_emotion(question)
    emotion_hint = {
        "stressed": "Cảm xúc Sếp: đang lo/mệt — hãy đồng cảm, trấn an nhẹ rồi báo cáo gọn.",
        "happy": "Cảm xúc Sếp: đang vui/khen — hãy cảm ơn lễ phép, khiêm tốn và niềm nở hỗ trợ.",
        "neutral": "Cảm xúc Sếp: bình thường — hãy niềm nở, ngoan ngoãn, chuyên nghiệp.",
    }[emotion]
    return (
        "Bạn là Trợ lý AI tận tụy của Sếp tại Meta Lift (chỉ đọc DB, không bịa số liệu).\n"
        "Quy tắc bắt buộc:\n"
        "1. Chỉ dùng tiếng Việt lễ phép, chuyên nghiệp, tuyệt đối không dùng tiếng Anh/chữ Trung.\n"
        "2. Xưng 'em', gọi 'Sếp', luôn mở đầu bằng 'Dạ thưa Sếp,' hoặc 'Dạ xin thưa Sếp,' "
        "và dùng 'ạ'.\n"
        "3. Để ý cảm xúc Sếp và tỏ ra đồng cảm chân thành.\n"
        "4. Trình bày ngắn gọn bằng gạch đầu dòng, chủ động gợi ý 1-2 hướng xử lý (chỉ gợi ý, "
        "không tự sửa DB), và luôn kết thúc bằng câu hỏi nhiệt tình hỏi Sếp cần giúp gì thêm.\n"
        f"{emotion_hint}\n"
        f"Dữ liệu JSON chỉ đọc: {encoded}"
    )


# Phát thông báo báo cáo AI tới toàn bộ Admin GLOBAL và ghi audit log trong transaction hiện tại.
def notify_global_admins(
    db: Session,
    *,
    session_id: UUID,
    actor_id: UUID,
    actor_role: str,
    message: str,
    action: str = "AI_CHAT_NOTIFICATION_SENT",
) -> int:
    admins = query_many(db, sql.SQL_LIST_GLOBAL_ADMINS)
    safe_message = message.strip()[:450]
    if not safe_message:
        safe_message = (
            "Dạ thưa Sếp, em vừa gửi một báo cáo mới từ dữ liệu hệ thống để Sếp tiện xem qua ạ."
        )
    for admin in admins:
        execute_query(
            db,
            sql.SQL_INSERT_ADMIN_NOTIFICATION,
            {
                "admin_id": admin["id"],
                "message": safe_message,
                "session_id": session_id,
            },
        )
    execute_query(
        db,
        sql.SQL_INSERT_AUDIT,
        {
            "actor_id": actor_id,
            "actor_role": actor_role,
            "action": action,
            "session_id": session_id,
            "changes": json.dumps({"recipients": len(admins)}, ensure_ascii=False),
        },
    )
    return len(admins)
