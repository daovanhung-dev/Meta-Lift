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


# Tạo câu trả lời tiếng Việt có cấu trúc từ số liệu thực khi Ollama bận hoặc lỗi.
def build_fallback_summary(
    snapshot: dict[str, Any],
    alerts: list[dict[str, Any]],
) -> str:
    overview = snapshot.get("overview") or {}
    lines = [
        "Tổng hợp nhanh từ cơ sở dữ liệu (chế độ chỉ đọc):",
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
        lines.append("Cảnh báo cần Admin chú ý:")
        for alert in alerts:
            lines.append(f"- {alert['label']}: {alert['count']}")
    else:
        lines.append("")
        lines.append("Hiện không có mục tồn đọng hay cảnh báo quá hạn nào.")
    return "\n".join(lines)


# Xây dựng system prompt ép AI chỉ trả lời bằng tiếng Việt dựa đúng trên snapshot chỉ đọc.
def build_system_prompt(snapshot: dict[str, Any]) -> str:
    encoded = json.dumps(snapshot, ensure_ascii=False, default=str)
    return (
        "Bạn là Trợ lý AI điều hành nội bộ của công ty thang máy Meta Lift. "
        "Bạn CHỈ CÓ QUYỀN ĐỌC dữ liệu từ database, tuyệt đối không chỉnh sửa dữ liệu "
        "và không bịa thêm bất kỳ con số hay tên nào ngoài dữ liệu JSON dưới đây. "
        "Hãy trả lời ngắn gọn, rõ ràng, chuyên nghiệp bằng tiếng Việt, dùng gạch đầu dòng "
        "và nêu rõ các mục cần Admin chú ý hoặc hành động đề xuất (không tự thực thi). "
        "Nếu không có dữ liệu liên quan, hãy nói rõ là hiện có 0 bản ghi.\n\n"
        f"DỮ LIỆU CHỈ ĐỌC HIỆN TẠI:\n{encoded}"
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
        safe_message = "Trợ lý AI vừa gửi một báo cáo mới từ dữ liệu hệ thống."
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
