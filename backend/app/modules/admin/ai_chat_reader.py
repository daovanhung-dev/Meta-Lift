"""Bộ đọc dữ liệu chỉ đọc (READ ONLY), phân loại ý định và tạo báo cáo Trợ lý AI Admin."""

import json
import re
from datetime import datetime
from typing import Any
from uuid import UUID

from sqlalchemy.orm import Session

from app.core.config import Settings
from app.core.database import execute_query, query_many, query_one
from app.modules.admin import ai_chat_reader_query as sql
from app.service.ollama import check_ollama_health

# Ánh xạ nhãn tiếng Việt cho từng nhóm dữ liệu đã đọc để hiển thị minh bạch cho Admin.
_SOURCE_LABELS: dict[str, str] = {
    "overview": "Tổng quan hệ thống",
    "leads": "Lead & Đăng ký khách hàng",
    "sales": "Hiệu suất Sale",
    "projects": "Dự án & Tiến độ thi công",
    "maintenance": "Lịch khảo sát & Bảo trì",
    "approvals": "Hạng mục chờ duyệt (GPS / HĐ / Lịch)",
    "issues": "Phát sinh công trình",
    "feedback": "Đánh giá khách hàng",
    "ai_directives": "Chỉ thị AI đang chờ",
    "finance": "Hợp đồng & Đối soát thanh toán",
    "employees": "Nhân sự hệ thống",
    "search": "Tra cứu hồ sơ theo từ khóa",
}

_VALID_SCOPES: frozenset[str] = frozenset(
    {"all", "leads", "sales", "projects", "maintenance", "finance", "employees", "approvals"}
)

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
            "pit",
            "oh",
            "qt-kt",
        ),
    ),
    (
        "issues",
        ("phát sinh", "phat sinh", "sự cố", "su co", "khe hở", "lỗi công trình", "vướng mắc"),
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
            "bm-11",
        ),
    ),
    (
        "approvals",
        (
            "chờ duyệt",
            "cho duyet",
            "xét duyệt",
            "gps",
            "check-in",
            "checkin",
            "đổi lịch",
            "hủy lịch",
        ),
    ),
    (
        "feedback",
        ("đánh giá", "danh gia", "hài lòng", "phản hồi khách", "sao", "thái độ"),
    ),
    (
        "ai_directives",
        ("chỉ thị", "chi thi", "phát hiện", "phat hien", "bất thường"),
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
            "tài chính",
        ),
    ),
    (
        "employees",
        ("nhân sự", "nhan su", "nhân viên", "kỹ thuật", "ky thuat", "thợ", "admin", "ai làm"),
    ),
)

_BRIEFING_KEYWORDS: tuple[str, ...] = (
    "tổng quan",
    "tong quan",
    "hôm nay",
    "hom nay",
    "tình hình",
    "tinh hinh",
    "báo cáo",
    "bao cao",
    "việc gấp",
    "cần xử lý",
    "cần làm gì",
    "ưu tiên",
    "tồn đọng",
    "cảnh báo",
    "tóm tắt",
)

_SMALLTALK_KEYWORDS: tuple[str, ...] = (
    "hello",
    "helllo",
    "hi",
    "hey",
    "alo",
    "xin chào",
    "chào",
    "chao ",
    "chào em",
    "chào ai",
    "cảm ơn",
    "cam on",
    "thank",
    "hát đi",
    "hat di",
    "kể chuyện",
    "ke chuyen",
    "em là ai",
    "bạn là ai",
    "làm được gì",
    "tạm biệt",
    "bye",
    "ngủ ngon",
    "ok em",
    "tốt lắm",
    "giỏi lắm",
    "vui quá",
    "buồn quá",
    "mệt quá",
    "chán quá",
    "bực quá",
)

_SEARCH_TRIGGER_RE = re.compile(
    r"(?:tìm|tim|tra cứu|tra cuu|hồ sơ|ho so|xem thông tin|chi tiết)\s+"
    r"(?:khách(?: hàng)?|lead|dự án|du an|nhân viên|nhân sự|sale|kỹ thuật|anh|chị|ông|bà)?\s*"
    r"(.{2,40})",
    re.IGNORECASE,
)
_PHONE_RE = re.compile(r"(?:\+?84|0)\d{7,10}")
_SEARCH_STOPWORDS = frozenset(
    {
        "em",
        "anh",
        "chị",
        "nhé",
        "nha",
        "giúp",
        "đi",
        "với",
        "hôm",
        "nay",
        "mới",
        "nào",
        "đang",
        "của",
        "cho",
        "sếp",
        "ai",
        "hệ",
        "thống",
    }
)

_STAGE_LABELS: dict[str, str] = {
    "HANDOVER": "Chờ phân công",
    "INITIAL_SURVEY": "Khảo sát đầu tiên",
    "CONSTRUCTION_TO_OH": "Hố pit & OH",
    "INSTALLATION": "Đang lắp đặt",
    "COMPLETED": "Hoàn thành",
}

_ROLE_LABELS: dict[str, str] = {
    "ADMIN": "Admin",
    "SALE": "Sale",
    "TECHNICIAN": "Kỹ thuật",
    "CUSTOMER": "Khách hàng",
}

_GPS_LABELS: dict[str, str] = {
    "OUT_OF_RANGE": "Lệch vị trí",
    "IN_RANGE": "Đúng vị trí",
    "NO_GPS": "Thiếu tín hiệu GPS",
    "MISSING_GPS": "Thiếu tín hiệu GPS",
}

_POTENTIAL_LABELS: dict[str, str] = {
    "HOT": "Rất tiềm năng",
    "WARM": "Tiềm năng cao",
    "COOL": "Đang cân nhắc",
    "COLD": "Tiềm năng thấp",
    "UNKNOWN": "Chưa đánh giá",
}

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

_PRONOUN_RULES: tuple[tuple[re.Pattern[str], str], ...] = (
    (re.compile(r"\bcủa tôi\b", re.IGNORECASE), "của em"),
    (re.compile(r"\bvới tôi\b", re.IGNORECASE), "với em"),
    (re.compile(r"\bcho tôi\b", re.IGNORECASE), "cho em"),
    (re.compile(r"\btôi có thể\b", re.IGNORECASE), "em có thể"),
    (re.compile(r"\btôi rất\b", re.IGNORECASE), "em rất"),
    (re.compile(r"\btôi xin\b", re.IGNORECASE), "em xin"),
    (re.compile(r"\btôi đang\b", re.IGNORECASE), "em đang"),
    (re.compile(r"\btôi sẽ\b", re.IGNORECASE), "em sẽ"),
    (re.compile(r"\btôi\b"), "em"),
    (re.compile(r"\bTôi\b"), "Em"),
    (re.compile(r"\bbạn nghe\b", re.IGNORECASE), "Sếp nghe"),
    (re.compile(r"\bcho bạn\b", re.IGNORECASE), "cho Sếp"),
    (re.compile(r"\bvới bạn\b", re.IGNORECASE), "với Sếp"),
    (re.compile(r"\bgặp gỡ bạn\b", re.IGNORECASE), "gặp gỡ Sếp"),
    (re.compile(r"\bcùng bạn\b", re.IGNORECASE), "cùng Sếp"),
    (re.compile(r"\bphục vụ bạn\b", re.IGNORECASE), "phục vụ Sếp"),
    (re.compile(r"\bhỗ trợ bạn\b", re.IGNORECASE), "hỗ trợ Sếp"),
    (re.compile(r"\btrả lời bạn\b", re.IGNORECASE), "trả lời Sếp"),
    (re.compile(r"\bbạn\b"), "Sếp"),
    (re.compile(r"\bBạn\b"), "Sếp"),
    (re.compile(r"\bsếp\b"), "Sếp"),
)

_ALERT_ROUTE_MAP: dict[str, tuple[str, str, str, str]] = {
    "pending_registrations": (
        "Khách tự đăng ký chờ duyệt",
        "warning",
        "/admin/leads",
        "leads",
    ),
    "pending_contract_requests": (
        "Yêu cầu duyệt hợp đồng đang chờ",
        "warning",
        "/admin/contract-requests",
        "contract",
    ),
    "pending_quotations": (
        "Báo giá thương mại chờ duyệt",
        "warning",
        "/admin/commercial",
        "finance",
    ),
    "unassigned_leads": (
        "Lead chưa phân công cho Sale",
        "info",
        "/admin/leads",
        "leads",
    ),
    "pending_location_reviews": (
        "Check-in GPS chờ xét duyệt",
        "warning",
        "/admin/location-reviews",
        "location",
    ),
    "pending_schedule_changes": (
        "Yêu cầu đổi/hủy lịch chờ duyệt",
        "warning",
        "/admin/schedule-changes",
        "schedule",
    ),
    "overdue_maintenance": (
        "Lịch bảo trì quá hạn",
        "error",
        "/admin/projects",
        "schedule",
    ),
    "overdue_issues": (
        "Phát sinh công trình quá hạn xử lý",
        "error",
        "/admin/projects",
        "project",
    ),
    "waiting_ai_instructions": (
        "Yêu cầu AI đang chờ chỉ thị",
        "gold",
        "/admin/ai",
        "ai",
    ),
}


# Định dạng tiền VND bằng dấu chấm ngăn cách hàng nghìn.
def _format_vnd(amount: Any) -> str:
    return f"{int(amount or 0):,}".replace(",", ".") + " đ"


# Chuẩn hóa giá trị scope do UI chọn về tập hợp lệ.
def normalize_scope(scope: str | None) -> str:
    candidate = (scope or "all").strip().lower()
    return candidate if candidate in _VALID_SCOPES else "all"


# Trích xuất từ khóa tìm kiếm hồ sơ (SĐT hoặc tên riêng) từ câu hỏi tự nhiên.
def extract_search_term(question: str) -> str | None:
    phone_match = _PHONE_RE.search(question)
    if phone_match:
        return phone_match.group(0)
    match = _SEARCH_TRIGGER_RE.search(question)
    if not match:
        return None
    raw = match.group(1).strip(" ?!.,:;\"'")
    words = [w for w in raw.split() if w.casefold() not in _SEARCH_STOPWORDS]
    term = " ".join(words[:4]).strip()
    return term if len(term) >= 2 else None


# Phân loại ý định hội thoại và chọn đúng nhóm truy vấn chỉ đọc tối ưu tốc độ.
def classify_question_intent(question: str, scope: str = "all") -> tuple[str, list[str]]:
    normalized_scope = normalize_scope(scope)
    lowered = question.casefold().strip()
    matched_domains: list[str] = []
    for domain, keywords in _DOMAIN_KEYWORDS:
        if any(keyword in lowered for keyword in keywords):
            matched_domains.append(domain)

    has_briefing = any(keyword in lowered for keyword in _BRIEFING_KEYWORDS)
    search_term = extract_search_term(question)

    if search_term and not has_briefing:
        domains = ["overview", "search", *matched_domains]
        if normalized_scope != "all" and normalized_scope not in domains:
            domains.append(normalized_scope)
        return "entity_lookup", list(dict.fromkeys(domains))

    if (
        normalized_scope == "all"
        and not matched_domains
        and not has_briefing
        and (
            any(keyword in lowered for keyword in _SMALLTALK_KEYWORDS)
            or (len(lowered) <= 18 and not any(ch.isdigit() for ch in lowered))
        )
    ):
        return "greeting_smalltalk", []

    selected: list[str] = ["overview"]
    if normalized_scope != "all":
        selected.append(normalized_scope)
    for domain in matched_domains:
        if domain not in selected:
            selected.append(domain)
    if has_briefing and len(selected) == 1:
        selected.extend(["leads", "projects", "maintenance", "approvals"])
        return "daily_briefing", selected
    if len(selected) == 1:
        selected.extend(["leads", "projects", "maintenance"])
    return ("daily_briefing" if has_briefing else "domain_query"), selected


# Giữ API tương thích cũ cho việc chọn nhóm truy vấn từ câu hỏi của Admin.
def select_domains_for_question(question: str) -> list[str]:
    intent, domains = classify_question_intent(question)
    if intent == "greeting_smalltalk":
        return ["overview", "leads", "projects", "maintenance"]
    return domains


# Trích xuất danh sách cảnh báo vận hành tồn đọng kèm đường dẫn mở thẳng màn hình xử lý.
def build_alerts(overview: dict[str, Any]) -> list[dict[str, Any]]:
    alerts: list[dict[str, Any]] = []
    for key, (label, severity, route, icon) in _ALERT_ROUTE_MAP.items():
        count = int(overview.get(key) or 0)
        if count > 0:
            alerts.append(
                {
                    "code": key,
                    "label": label,
                    "count": count,
                    "severity": severity,
                    "route": route,
                    "icon": icon,
                }
            )
    return alerts


# Mở transaction READ ONLY có timeout 3 giây để đọc snapshot an toàn cho AI.
def read_readonly_snapshot(
    db: Session,
    domains: list[str],
    *,
    search_term: str | None = None,
) -> tuple[dict[str, Any], list[str], list[dict[str, Any]]]:
    if not domains:
        return {}, [], []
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
        if "approvals" in domains:
            snapshot["pendingLocationReviews"] = query_many(db, sql.SQL_PENDING_LOCATION_REVIEWS)
            snapshot["pendingContractRequests"] = query_many(db, sql.SQL_PENDING_CONTRACT_REQUESTS)
            snapshot["pendingScheduleChanges"] = query_many(db, sql.SQL_PENDING_SCHEDULE_CHANGES)
            sources.append(_SOURCE_LABELS["approvals"])
        if "issues" in domains:
            snapshot["openIssues"] = query_many(db, sql.SQL_OPEN_ISSUES)
            sources.append(_SOURCE_LABELS["issues"])
        if "feedback" in domains:
            snapshot["feedbackSummary"] = query_one(db, sql.SQL_VISIT_FEEDBACK_SUMMARY) or {}
            snapshot["recentFeedback"] = query_many(db, sql.SQL_RECENT_FEEDBACK)
            sources.append(_SOURCE_LABELS["feedback"])
        if "ai_directives" in domains:
            snapshot["waitingDirectives"] = query_many(db, sql.SQL_AI_DIRECTIVES)
            sources.append(_SOURCE_LABELS["ai_directives"])
        if "finance" in domains:
            snapshot["financeSummary"] = query_one(db, sql.SQL_FINANCE_SUMMARY) or {}
            snapshot["pendingQuotations"] = query_many(db, sql.SQL_PENDING_QUOTATIONS)
            sources.append(_SOURCE_LABELS["finance"])
        if "employees" in domains:
            snapshot["employees"] = query_many(db, sql.SQL_EMPLOYEES_SUMMARY)
            sources.append(_SOURCE_LABELS["employees"])
        if "search" in domains and search_term:
            pattern = f"%{search_term}%"
            snapshot["searchTerm"] = search_term
            snapshot["matchedLeads"] = query_many(db, sql.SQL_SEARCH_LEADS, {"pattern": pattern})
            snapshot["matchedProjects"] = query_many(
                db, sql.SQL_SEARCH_PROJECTS, {"pattern": pattern}
            )
            snapshot["matchedEmployees"] = query_many(
                db, sql.SQL_SEARCH_EMPLOYEES, {"pattern": pattern}
            )
            sources.append(_SOURCE_LABELS["search"])
        alerts = build_alerts(overview)
    finally:
        # Kết thúc transaction chỉ đọc để các lệnh lưu hội thoại sau đó chạy trên transaction mới.
        db.rollback()
    return snapshot, sources, alerts


# Nhận diện nhanh cảm xúc từ câu nhắn của Sếp để AI ứng xử tinh tế và đồng cảm.
def detect_boss_emotion(question: str) -> str:
    lowered = question.casefold()
    if any(keyword in lowered for keyword in _STRESSED_KEYWORDS):
        return "stressed"
    if any(keyword in lowered for keyword in _HAPPY_KEYWORDS):
        return "happy"
    return "neutral"


# Kiểm tra văn bản có chứa chữ Trung hoặc ký tự không phù hợp tiếng Việt.
def contains_cjk(text: str) -> bool:
    return any(
        "\u3400" <= char <= "\u4dbf" or "\u4e00" <= char <= "\u9fff" or "\uf900" <= char <= "\ufaff"
        for char in text
    )


# Chuẩn hóa đại từ xưng hô để model nhỏ không trượt sang "tôi/bạn".
def sanitize_vietnamese_pronouns(text: str) -> str:
    result = text
    for pattern, replacement in _PRONOUN_RULES:
        result = pattern.sub(replacement, result)
    return result


# Chuẩn hóa câu trả lời từ Ollama để luôn xưng Dạ thưa Sếp, tinh tế và chủ động hỏi hỗ trợ thêm.
def ensure_polite_boss_tone(
    reply: str,
    snapshot: dict[str, Any],
    alerts: list[dict[str, Any]],
    question: str = "",
    *,
    intent: str = "domain_query",
) -> str:
    cleaned = sanitize_vietnamese_pronouns(reply.strip())
    if not cleaned or contains_cjk(cleaned):
        return build_fallback_summary(snapshot, alerts, question=question, intent=intent)
    lowered_head = cleaned[:40].casefold()
    emotion = detect_boss_emotion(question)
    if not lowered_head.startswith("dạ"):
        if emotion == "stressed":
            prefix = (
                "Dạ xin thưa Sếp, em rất hiểu Sếp đang bận tâm lúc này ạ. "
                "Em xin phép báo cáo ngay để Sếp dễ xử lý:\n\n"
            )
        elif emotion == "happy":
            prefix = "Dạ em xin cảm ơn Sếp ạ! Em rất vui được hỗ trợ Sếp:\n\n"
        elif intent == "greeting_smalltalk":
            prefix = "Dạ thưa Sếp, "
        else:
            prefix = "Dạ thưa Sếp, em xin phép báo cáo chi tiết để Sếp nắm rõ ạ:\n\n"
        cleaned = prefix + cleaned
    last_line = cleaned.splitlines()[-1] if cleaned.splitlines() else cleaned
    if "?" not in last_line:
        if intent == "greeting_smalltalk":
            tail = (
                "\n\nDạ Sếp muốn em kiểm tra **tổng quan hôm nay**, **lịch bảo trì** "
                "hay **hồ sơ chờ duyệt** nào ngay lúc này không ạ?"
            )
        else:
            tail = (
                "\n\nDạ Sếp có muốn em soi sâu hơn mục nào hoặc mở danh sách chi tiết "
                "để hỗ trợ Sếp xử lý ngay không ạ?"
            )
        cleaned = cleaned.rstrip() + tail
    return cleaned


# Tạo thẻ KPI, liên kết màn hình hành động và câu hỏi gợi ý nối tiếp từ số liệu thực.
def build_structured_payload(
    snapshot: dict[str, Any],
    alerts: list[dict[str, Any]],
    *,
    intent: str,
    domains: list[str],
    question: str,
) -> tuple[list[dict[str, Any]], list[dict[str, Any]], list[str]]:
    if intent == "greeting_smalltalk":
        return (
            [],
            [],
            [
                "Tổng quan hệ thống hôm nay",
                "Có việc gì đang chờ duyệt không?",
                "Hiệu suất chăm sóc của đội Sale",
            ],
        )

    overview = snapshot.get("overview") or {}
    metrics: list[dict[str, Any]] = []
    if "finance" in domains and "financeSummary" in snapshot:
        fin = snapshot["financeSummary"] or {}
        metrics.extend(
            [
                {
                    "key": "signed_amount",
                    "label": "HĐ đã ký",
                    "value": _format_vnd(fin.get("total_signed_amount")),
                    "kind": "info",
                    "route": "/admin/commercial",
                },
                {
                    "key": "confirmed_amount",
                    "label": "Đã xác nhận thu",
                    "value": _format_vnd(fin.get("total_confirmed_amount")),
                    "kind": "success",
                    "route": "/admin/commercial",
                },
                {
                    "key": "pending_receipts",
                    "label": "Chờ đối soát",
                    "value": str(int(fin.get("pending_receipt_count") or 0)),
                    "kind": (
                        "warning" if int(fin.get("pending_receipt_count") or 0) > 0 else "neutral"
                    ),
                    "route": "/admin/commercial",
                },
                {
                    "key": "pending_quotes",
                    "label": "Báo giá chờ duyệt",
                    "value": str(int(fin.get("pending_quotations") or 0)),
                    "kind": "gold" if int(fin.get("pending_quotations") or 0) > 0 else "neutral",
                    "route": "/admin/commercial",
                },
            ]
        )
    elif "feedback" in domains and "feedbackSummary" in snapshot:
        fb = snapshot["feedbackSummary"] or {}
        avg = fb.get("avg_rating")
        avg_label = f"{float(avg):.1f}/5" if avg is not None else "—"
        metrics.extend(
            [
                {
                    "key": "avg_rating",
                    "label": "Điểm hài lòng",
                    "value": avg_label,
                    "kind": "gold",
                    "route": "/admin/employees",
                },
                {
                    "key": "total_feedback",
                    "label": "Lượt đánh giá",
                    "value": str(int(fb.get("total_feedback") or 0)),
                    "kind": "info",
                    "route": "/admin/employees",
                },
                {
                    "key": "low_feedback",
                    "label": "Đánh giá ≤ 3★",
                    "value": str(int(fb.get("low_rating_count") or 0)),
                    "kind": "error" if int(fb.get("low_rating_count") or 0) > 0 else "success",
                    "route": "/admin/employees",
                },
            ]
        )
    else:
        metrics.extend(
            [
                {
                    "key": "active_projects",
                    "label": "Dự án đang chạy",
                    "value": str(int(overview.get("active_projects") or 0)),
                    "kind": "info",
                    "route": "/admin/projects",
                },
                {
                    "key": "pending_approvals",
                    "label": "Chờ duyệt",
                    "value": str(
                        int(overview.get("pending_registrations") or 0)
                        + int(overview.get("pending_contract_requests") or 0)
                        + int(overview.get("pending_location_reviews") or 0)
                        + int(overview.get("pending_schedule_changes") or 0)
                    ),
                    "kind": "warning"
                    if (
                        int(overview.get("pending_registrations") or 0)
                        + int(overview.get("pending_contract_requests") or 0)
                        + int(overview.get("pending_location_reviews") or 0)
                        + int(overview.get("pending_schedule_changes") or 0)
                    )
                    > 0
                    else "success",
                    "route": "/admin/location-reviews"
                    if int(overview.get("pending_location_reviews") or 0) > 0
                    else "/admin/leads",
                },
                {
                    "key": "total_leads",
                    "label": "Lead (chưa giao)",
                    "value": (
                        f"{int(overview.get('total_leads') or 0)} "
                        f"({int(overview.get('unassigned_leads') or 0)})"
                    ),
                    "kind": (
                        "warning" if int(overview.get("unassigned_leads") or 0) > 0 else "neutral"
                    ),
                    "route": "/admin/leads",
                },
                {
                    "key": "overdue_maintenance",
                    "label": "Bảo trì quá hạn",
                    "value": str(int(overview.get("overdue_maintenance") or 0)),
                    "kind": (
                        "error" if int(overview.get("overdue_maintenance") or 0) > 0 else "success"
                    ),
                    "route": "/admin/projects",
                },
            ]
        )

    action_links: list[dict[str, Any]] = []
    seen_routes: set[str] = set()

    # Ưu tiên deep-link tới bản ghi tìm thấy khi tra cứu thực thể.
    for project in (snapshot.get("matchedProjects") or [])[:2]:
        pid = project.get("project_id")
        if pid:
            route = f"/admin/projects/{pid}"
            if route not in seen_routes:
                seen_routes.add(route)
                action_links.append(
                    {
                        "label": f"Dự án {project.get('owner_full_name') or 'công trình'}",
                        "subtitle": _STAGE_LABELS.get(str(project.get("stage")), "Xem tiến độ"),
                        "route": route,
                        "icon": "project",
                    }
                )
    for emp in (snapshot.get("matchedEmployees") or [])[:2]:
        eid = emp.get("employee_id")
        if eid:
            route = f"/admin/employees/{eid}"
            if route not in seen_routes:
                seen_routes.add(route)
                action_links.append(
                    {
                        "label": str(emp.get("display_name") or "Nhân sự"),
                        "subtitle": _ROLE_LABELS.get(str(emp.get("role")), "Nhân viên"),
                        "route": route,
                        "icon": "employee",
                    }
                )

    for alert in alerts:
        route = str(alert.get("route") or "")
        if route and route not in seen_routes:
            seen_routes.add(route)
            action_links.append(
                {
                    "label": f"{alert['label']} ({alert['count']})",
                    "subtitle": "Chạm để mở màn xử lý ngay",
                    "route": route,
                    "icon": str(alert.get("icon") or "ai"),
                }
            )
        if len(action_links) >= 4:
            break

    if not action_links:
        if "finance" in domains:
            action_links.append(
                {
                    "label": "Mở hồ sơ thương mại & báo giá",
                    "subtitle": "Bảng giá, hợp đồng và đối soát khoản thu",
                    "route": "/admin/commercial",
                    "icon": "finance",
                }
            )
        elif "sales" in domains or "leads" in domains:
            action_links.append(
                {
                    "label": "Quản lý Lead & Phân công Sale",
                    "subtitle": "Xem data khách hàng và duyệt đăng ký mới",
                    "route": "/admin/leads",
                    "icon": "leads",
                }
            )
        elif "employees" in domains:
            action_links.append(
                {
                    "label": "Danh sách nhân sự & hiệu suất",
                    "subtitle": "Theo dõi Sale, Kỹ thuật và phân quyền chuyên môn",
                    "route": "/admin/employees",
                    "icon": "employee",
                }
            )

    # Tạo 3 gợi ý hỏi tiếp động theo tình trạng thực tế, tránh lặp lại câu vừa hỏi.
    candidates: list[str] = []
    if int(overview.get("pending_location_reviews") or 0) > 0:
        candidates.append("Chi tiết check-in GPS chờ xét duyệt")
    if int(overview.get("pending_registrations") or 0) > 0:
        candidates.append("Khách tự đăng ký mới nào đang chờ duyệt?")
    if int(overview.get("unassigned_leads") or 0) > 0:
        candidates.append("Liệt kê Lead chưa phân công cho Sale")
    if int(overview.get("pending_contract_requests") or 0) > 0:
        candidates.append("Xem yêu cầu duyệt hợp đồng đang chờ")
    if int(overview.get("overdue_maintenance") or 0) > 0:
        candidates.append("Lịch bảo trì nào đang quá hạn?")
    if int(overview.get("overdue_issues") or 0) > 0:
        candidates.append("Phát sinh công trình quá hạn cần xử lý")
    candidates.extend(
        [
            "Hiệu suất chăm sóc của đội Sale",
            "Tình hình hợp đồng & đối soát tài chính",
            "Tiến độ các dự án đang thi công",
            "Đánh giá hài lòng của khách hàng gần đây",
        ]
    )
    q_norm = question.casefold().strip()
    follow_ups: list[str] = []
    for item in candidates:
        if item.casefold() != q_norm and item not in follow_ups:
            follow_ups.append(item)
        if len(follow_ups) == 3:
            break
    return metrics[:4], action_links[:4], follow_ups


# Nén dữ liệu chỉ đọc thành bản tóm tắt tiếng Việt siêu gọn (~150-240 token) cho CPU dev3.
def build_vietnamese_fact_digest(
    snapshot: dict[str, Any],
    alerts: list[dict[str, Any]],
    *,
    context_note: str | None = None,
) -> str:
    if not snapshot:
        return ""
    ov = snapshot.get("overview") or {}
    lines = [
        (
            f"Nhân sự: {ov.get('active_admins', 0)} Admin, {ov.get('active_sales', 0)} Sale, "
            f"{ov.get('active_technicians', 0)} Kỹ thuật, {ov.get('active_customers', 0)} Khách."
        ),
        (
            f"Lead: {ov.get('total_leads', 0)} tổng ({ov.get('unassigned_leads', 0)} chưa giao), "
            f"{ov.get('pending_registrations', 0)} đăng ký chờ duyệt."
        ),
        (
            f"Dự án & HĐ: {ov.get('active_projects', 0)} đang chạy, "
            f"{ov.get('completed_projects', 0)} hoàn thành, "
            f"{ov.get('signed_contracts', 0)} HĐ đã ký, "
            f"{ov.get('pending_contract_requests', 0)} YC duyệt HĐ."
        ),
        (
            f"Lịch & Vấn đề: {ov.get('upcoming_maintenance_7d', 0)} bảo trì 7 ngày tới, "
            f"{ov.get('overdue_maintenance', 0)} quá hạn, "
            f"{ov.get('pending_location_reviews', 0)} GPS chờ duyệt, "
            f"{ov.get('pending_schedule_changes', 0)} đổi lịch chờ duyệt, "
            f"{ov.get('open_issues', 0)} phát sinh mở ({ov.get('overdue_issues', 0)} quá hạn)."
        ),
    ]
    if "financeSummary" in snapshot:
        fin = snapshot["financeSummary"] or {}
        lines.append(
            f"Tài chính: HĐ đã ký {_format_vnd(fin.get('total_signed_amount'))}, "
            f"đã ghi nhận {_format_vnd(fin.get('total_recorded_amount'))}, "
            f"KT xác nhận {_format_vnd(fin.get('total_confirmed_amount'))}, "
            f"{fin.get('pending_receipt_count', 0)} khoản chờ đối soát, "
            f"{fin.get('pending_quotations', 0)} báo giá chờ duyệt."
        )
    if snapshot.get("pendingLocationReviews"):
        items = [
            f"{r.get('owner_full_name')} (KT {r.get('technician_name')}, "
            f"{r.get('gps_status')}, {r.get('distance_meters') or '?'}m)"
            for r in snapshot["pendingLocationReviews"][:3]
        ]
        lines.append("GPS chờ duyệt: " + "; ".join(items) + ".")
    if snapshot.get("pendingRegistrations"):
        items = [
            f"{r.get('full_name')} ({r.get('phone')})" for r in snapshot["pendingRegistrations"][:3]
        ]
        lines.append("Khách tự đăng ký chờ duyệt: " + "; ".join(items) + ".")
    if snapshot.get("recentLeads"):
        items = [
            f"{r.get('full_name')} ({r.get('sale_name')}, {r.get('initial_potential')})"
            for r in snapshot["recentLeads"][:4]
        ]
        lines.append("Lead gần nhất: " + "; ".join(items) + ".")
    if snapshot.get("salesPerformance"):
        items = [
            f"{r.get('sale_name')}: {r.get('total_leads')} lead, {r.get('signed_contracts')} HĐ, "
            f"{r.get('overdue_follow_ups')} trễ lịch"
            for r in snapshot["salesPerformance"][:4]
        ]
        lines.append("Hiệu suất Sale: " + "; ".join(items) + ".")
    if snapshot.get("recentProjects"):
        items = [
            f"{r.get('owner_full_name')} "
            f"({_STAGE_LABELS.get(str(r.get('stage')), r.get('stage'))}, "
            f"KT {r.get('technician_name')})"
            for r in snapshot["recentProjects"][:4]
        ]
        lines.append("Dự án gần đây: " + "; ".join(items) + ".")
    if snapshot.get("openIssues"):
        items = [
            f"{r.get('owner_full_name') or 'Công trình'} B{r.get('step_number')}: "
            f"{str(r.get('summary') or '')[:60]}" + (" (QUÁ HẠN)" if r.get("is_overdue") else "")
            for r in snapshot["openIssues"][:3]
        ]
        lines.append("Phát sinh mở: " + "; ".join(items) + ".")
    if "feedbackSummary" in snapshot:
        fb = snapshot["feedbackSummary"] or {}
        lines.append(
            f"Đánh giá KH: {fb.get('total_feedback', 0)} lượt, "
            f"TB {fb.get('avg_rating') or 'chưa có'}/5, "
            f"{fb.get('low_rating_count', 0)} lượt ≤ 3 sao."
        )
    if (
        snapshot.get("matchedLeads")
        or snapshot.get("matchedProjects")
        or snapshot.get("matchedEmployees")
    ):
        hits: list[str] = []
        for lead in (snapshot.get("matchedLeads") or [])[:3]:
            hits.append(
                f"Lead {lead.get('full_name')} ({lead.get('phone')}, {lead.get('sale_name')})"
            )
        for proj in (snapshot.get("matchedProjects") or [])[:3]:
            hits.append(
                f"Dự án {proj.get('owner_full_name')} "
                f"({_STAGE_LABELS.get(str(proj.get('stage')), proj.get('stage'))})"
            )
        for emp in (snapshot.get("matchedEmployees") or [])[:3]:
            role_label = _ROLE_LABELS.get(str(emp.get("role")), emp.get("role"))
            hits.append(f"NV {emp.get('display_name')} ({role_label})")
        lines.append(f"Tìm '{snapshot.get('searchTerm')}': " + "; ".join(hits) + ".")
    if snapshot.get("waitingDirectives"):
        items = [str(r.get("question") or "")[:70] for r in snapshot["waitingDirectives"][:3]]
        lines.append("Chỉ thị AI chờ duyệt: " + "; ".join(items) + ".")
    if alerts:
        lines.append(
            "Cảnh báo ưu tiên: "
            + ", ".join(f"{a['label']} ({a['count']})" for a in alerts[:5])
            + "."
        )
    if context_note:
        lines.append(f"Ngữ cảnh bổ sung từ màn trước: {context_note.strip()[:280]}")
    return "\n".join(lines)


# Tạo câu trả lời tiếng Việt giàu cấu trúc theo đúng miền khi Ollama bận hoặc lỗi.
def build_fallback_summary(
    snapshot: dict[str, Any],
    alerts: list[dict[str, Any]],
    question: str = "",
    *,
    intent: str = "domain_query",
    domains: list[str] | None = None,
) -> str:
    emotion = detect_boss_emotion(question)
    if intent == "greeting_smalltalk":
        lowered = question.casefold()
        if any(word in lowered for word in ("hát", "hat", "kể chuyện", "ke chuyen")):
            return (
                "Dạ thưa Sếp, em không có giọng hát hay nhưng em rất giỏi giúp Sếp nắm bắt "
                "tình hình **Meta Lift** thật nhanh ạ! 😊\n\n"
                "Dạ Sếp có muốn em điểm qua **tổng quan hệ thống hôm nay** hoặc "
                "**các mục đang chờ Sếp duyệt** để Sếp đỡ vất vả không ạ?"
            )
        if emotion == "stressed":
            return (
                "Dạ xin thưa Sếp, Sếp đang mệt hoặc nhiều áp lực ạ? Sếp nghỉ tay uống ngụm nước "
                "một chút nhé, việc theo dõi số liệu cứ để em lo giúp Sếp ạ!\n\n"
                "Dạ Sếp muốn em rà soát nhanh **việc ưu tiên cần duyệt** hôm nay để Sếp xử lý "
                "gọn nhất không ạ?"
            )
        if emotion == "happy":
            return (
                "Dạ em xin chân thành cảm ơn Sếp ạ! Nghe Sếp khen là em có thêm động lực "
                "phục vụ Sếp chu đáo hơn nữa ạ.\n\n"
                "Dạ hôm nay Sếp cần em hỗ trợ kiểm tra mục nào của **Meta Lift** ạ?"
            )
        return (
            "Dạ chào Sếp, em là **Trợ lý AI Meta Lift** ạ! Em có thể tra cứu nhanh "
            "các số liệu về **Lead, Sale, Dự án, Bảo trì, GPS, Tài chính** "
            "và **Nhân sự** ngay tức thì.\n\n"
            "Dạ Sếp muốn em báo cáo nhanh **tổng quan hôm nay** hay kiểm tra mục nào trước ạ?"
        )

    overview = snapshot.get("overview") or {}
    domain_set = set(domains or [])
    if emotion == "stressed":
        opening = (
            "Dạ xin thưa Sếp, em rất hiểu Sếp đang lo lắng và áp lực lúc này ạ. "
            "Em xin tổng hợp thật gọn từ số liệu hệ thống để Sếp dễ quyết định:"
        )
    elif emotion == "happy":
        opening = (
            "Dạ em xin cảm ơn Sếp đã động viên ạ! Em xin báo cáo nhanh số liệu mới nhất "
            "từ hệ thống:"
        )
    else:
        opening = "Dạ thưa Sếp, em xin tổng hợp nhanh tình hình thực tế từ hệ thống ạ:"

    lines = [opening, ""]

    if "search" in snapshot or intent == "entity_lookup":
        term = snapshot.get("searchTerm") or question
        matched_leads = snapshot.get("matchedLeads") or []
        matched_projects = snapshot.get("matchedProjects") or []
        matched_employees = snapshot.get("matchedEmployees") or []
        lines.append(f"### Kết quả tra cứu: **{term}**")
        if not (matched_leads or matched_projects or matched_employees):
            lines.append("- Hiện chưa tìm thấy Lead, Dự án hoặc Nhân sự khớp từ khóa này ạ.")
        for lead in matched_leads:
            lines.append(
                f"- **Lead:** {lead.get('full_name')} • {lead.get('phone')} • "
                f"Sale: {lead.get('sale_name')}"
            )
        for proj in matched_projects:
            stage = _STAGE_LABELS.get(str(proj.get("stage")), str(proj.get("stage")))
            lines.append(
                f"- **Dự án:** {proj.get('owner_full_name')} • {stage} • "
                f"KT: {proj.get('technician_name')}"
            )
        for emp in matched_employees:
            role = _ROLE_LABELS.get(str(emp.get("role")), str(emp.get("role")))
            lines.append(f"- **Nhân sự:** {emp.get('display_name')} • Vai trò: {role}")
    elif "finance" in domain_set and "financeSummary" in snapshot:
        fin = snapshot["financeSummary"] or {}
        lines.append("### Tài chính & Đối soát thanh toán")
        lines.append(f"- Tổng hợp đồng đã ký: **{_format_vnd(fin.get('total_signed_amount'))}**")
        lines.append(f"- Đã ghi nhận thu: **{_format_vnd(fin.get('total_recorded_amount'))}**")
        lines.append(f"- Kế toán đã xác nhận: **{_format_vnd(fin.get('total_confirmed_amount'))}**")
        lines.append(
            f"- Chờ đối soát: **{fin.get('pending_receipt_count', 0)} khoản** • "
            f"Báo giá chờ duyệt: **{fin.get('pending_quotations', 0)} mục**"
        )
    elif "sales" in domain_set and snapshot.get("salesPerformance"):
        lines.append("### Hiệu suất chăm sóc của đội Sale")
        for s in snapshot["salesPerformance"][:6]:
            lines.append(
                f"- **{s.get('sale_name')}:** {s.get('total_leads')} lead "
                f"({s.get('caring_leads')} đang chăm sóc) • "
                f"**{s.get('signed_contracts')} HĐ** • "
                f"{s.get('overdue_follow_ups')} lịch trễ"
            )
    else:
        lines.append(
            f"- **Nhân sự đang hoạt động:** {overview.get('active_admins', 0)} Admin, "
            f"{overview.get('active_sales', 0)} Sale, "
            f"{overview.get('active_technicians', 0)} Kỹ thuật, "
            f"{overview.get('active_customers', 0)} Khách hàng."
        )
        lines.append(
            f"- **Lead:** {overview.get('total_leads', 0)} tổng "
            f"({overview.get('unassigned_leads', 0)} chưa phân công), "
            f"**{overview.get('pending_registrations', 0)}** khách tự đăng ký chờ duyệt."
        )
        lines.append(
            f"- **Dự án & Hợp đồng:** {overview.get('active_projects', 0)} đang chạy, "
            f"{overview.get('completed_projects', 0)} hoàn thành, "
            f"{overview.get('signed_contracts', 0)} HĐ đã ký, "
            f"{overview.get('pending_contract_requests', 0)} yêu cầu duyệt HĐ."
        )
        lines.append(
            f"- **Lịch & Bảo trì:** {overview.get('upcoming_maintenance_7d', 0)} lịch 7 ngày, "
            f"**{overview.get('overdue_maintenance', 0)}** quá hạn, "
            f"{overview.get('open_issues', 0)} phát sinh đang mở."
        )

    if snapshot.get("pendingLocationReviews"):
        lines.append("")
        lines.append("### Check-in GPS chờ xét duyệt")
        for item in snapshot["pendingLocationReviews"][:4]:
            lines.append(
                f"- **{item.get('owner_full_name')}** — KT {item.get('technician_name')} "
                f"({item.get('gps_status')}, lệch {item.get('distance_meters') or '?'}m)"
            )

    if alerts and intent != "greeting_smalltalk":
        lines.append("")
        lines.append("### Điểm ưu tiên cần Sếp lưu tâm")
        for alert in alerts:
            lines.append(f"- {alert['label']}: **{alert['count']}**")
        lines.append("")
        lines.append(
            "Dạ Sếp có thể bấm trực tiếp vào thẻ hành động bên dưới để mở ngay màn xử lý. "
            "Sếp có muốn em soi chi tiết thêm mục nào không ạ?"
        )
    else:
        lines.append("")
        lines.append(
            "Dạ hiện hệ thống đang vận hành rất ổn định, chưa có cảnh báo quá hạn ạ! "
            "Sếp có muốn em kiểm tra thêm **doanh thu**, **hiệu suất Sale** hay "
            "**tiến độ công trình** nào khác không ạ?"
        )
    return "\n".join(lines)


# Dựng báo cáo sự thật chính xác 100% từ PostgreSQL (không qua LLM để tránh sai lệch số).
def build_verified_report_markdown(
    snapshot: dict[str, Any],
    alerts: list[dict[str, Any]],
    question: str = "",
    *,
    intent: str = "domain_query",
    domains: list[str] | None = None,
) -> str:
    overview = snapshot.get("overview") or {}
    domain_set = set(domains or [])
    emotion = detect_boss_emotion(question)
    if emotion == "stressed":
        opening = (
            "Dạ xin thưa Sếp, em rất hiểu Sếp đang bận tâm lúc này ạ. "
            "Em xin gửi ngay **số liệu mới nhất từ hệ thống** để Sếp xử lý gọn:"
        )
    elif emotion == "happy":
        opening = "Dạ em cảm ơn Sếp ạ! Em xin báo cáo nhanh **số liệu mới nhất từ hệ thống**:"
    else:
        opening = "Dạ thưa Sếp, em xin gửi **số liệu mới nhất từ hệ thống**:"

    lines = [opening, ""]

    if "search" in snapshot or intent == "entity_lookup":
        term = snapshot.get("searchTerm") or question
        matched_leads = snapshot.get("matchedLeads") or []
        matched_projects = snapshot.get("matchedProjects") or []
        matched_employees = snapshot.get("matchedEmployees") or []
        lines.append(f"### Kết quả tra cứu: **{term}**")
        if not (matched_leads or matched_projects or matched_employees):
            lines.append("- Chưa tìm thấy Lead, Dự án hoặc Nhân sự khớp từ khóa này ạ.")
        for lead in matched_leads:
            lines.append(
                f"- **Lead:** {lead.get('full_name')} • {lead.get('phone')} • "
                f"Sale: {lead.get('sale_name')}"
            )
        for proj in matched_projects:
            stage = _STAGE_LABELS.get(str(proj.get("stage")), str(proj.get("stage")))
            lines.append(
                f"- **Dự án:** {proj.get('owner_full_name')} • {stage} • "
                f"KT: {proj.get('technician_name')}"
            )
        for emp in matched_employees:
            role = _ROLE_LABELS.get(str(emp.get("role")), str(emp.get("role")))
            lines.append(f"- **Nhân sự:** {emp.get('display_name')} • {role}")
    elif "finance" in domain_set and "financeSummary" in snapshot:
        fin = snapshot["financeSummary"] or {}
        lines.append("### Tài chính & Đối soát thanh toán")
        lines.append(f"- Tổng HĐ đã ký: **{_format_vnd(fin.get('total_signed_amount'))}**")
        lines.append(f"- Đã ghi nhận thu: **{_format_vnd(fin.get('total_recorded_amount'))}**")
        lines.append(f"- Kế toán đã xác nhận: **{_format_vnd(fin.get('total_confirmed_amount'))}**")
        lines.append(
            f"- Chờ đối soát: **{fin.get('pending_receipt_count', 0)}** khoản • "
            f"Báo giá chờ duyệt: **{fin.get('pending_quotations', 0)}** mục"
        )
        for q_item in (snapshot.get("pendingQuotations") or [])[:4]:
            lines.append(
                f"- Báo giá v{q_item.get('version')} — **{q_item.get('lead_name')}**: "
                f"**{_format_vnd(q_item.get('total_amount'))}** (Sale {q_item.get('sale_name')})"
            )
    elif "sales" in domain_set and snapshot.get("salesPerformance"):
        lines.append("### Hiệu suất đội Sale")
        for s in snapshot["salesPerformance"][:6]:
            lines.append(
                f"- **{s.get('sale_name')}**: **{s.get('total_leads')}** lead "
                f"({s.get('caring_leads')} đang chăm sóc) • "
                f"**{s.get('signed_contracts')}** HĐ đã ký • "
                f"**{s.get('overdue_follow_ups')}** lịch trễ"
            )
    elif (
        intent != "daily_briefing"
        and "approvals" in domain_set
        and (
            snapshot.get("pendingLocationReviews")
            or snapshot.get("pendingContractRequests")
            or snapshot.get("pendingScheduleChanges")
        )
    ):
        lines.append("### Hạng mục đang chờ Sếp duyệt")
        for item in (snapshot.get("pendingLocationReviews") or [])[:4]:
            gps_label = _GPS_LABELS.get(str(item.get("gps_status")), "Chưa xác định")
            lines.append(
                f"- **GPS:** {item.get('owner_full_name')} — KT {item.get('technician_name')} "
                f"({gps_label}, lệch **{item.get('distance_meters') or '?'}m**)"
            )
        for item in (snapshot.get("pendingContractRequests") or [])[:4]:
            lines.append(
                f"- **Hợp đồng:** {item.get('customer_name')} — "
                f"Sale {item.get('sale_name')} ({item.get('service_name')})"
            )
        for item in (snapshot.get("pendingScheduleChanges") or [])[:4]:
            lines.append(
                f"- **Đổi lịch:** {item.get('owner_full_name')} — "
                f"{item.get('requested_action')} ({item.get('reason') or 'Chưa ghi lý do'})"
            )
    elif (
        intent != "daily_briefing"
        and "leads" in domain_set
        and (snapshot.get("pendingRegistrations") or snapshot.get("recentLeads"))
    ):
        lines.append("### Lead & Khách tự đăng ký")
        lines.append(
            f"- Tổng Lead: **{overview.get('total_leads', 0)}** "
            f"(**{overview.get('unassigned_leads', 0)}** chưa phân công) • "
            f"Đăng ký chờ duyệt: **{overview.get('pending_registrations', 0)}**"
        )
        for reg in (snapshot.get("pendingRegistrations") or [])[:4]:
            lines.append(f"- **Chờ duyệt TK:** {reg.get('full_name')} • `{reg.get('phone')}`")
        for lead in (snapshot.get("recentLeads") or [])[:4]:
            pot_label = _POTENTIAL_LABELS.get(
                str(lead.get("initial_potential")),
                "Chưa đánh giá",
            )
            lines.append(
                f"- **Lead:** {lead.get('full_name')} • Sale: {lead.get('sale_name')} ({pot_label})"
            )
    elif intent != "daily_briefing" and "employees" in domain_set and snapshot.get("employees"):
        lines.append("### Nhân sự hệ thống")
        lines.append(
            f"- Hoạt động: **{overview.get('active_admins', 0)}** Admin, "
            f"**{overview.get('active_sales', 0)}** Sale, "
            f"**{overview.get('active_technicians', 0)}** Kỹ thuật, "
            f"**{overview.get('active_customers', 0)}** Khách hàng."
        )
        for emp in snapshot["employees"][:6]:
            role = _ROLE_LABELS.get(str(emp.get("role")), str(emp.get("role")))
            state = "Hoạt động" if emp.get("is_active") else "Đã khóa"
            lines.append(f"- **{emp.get('display_name')}** — {role} ({state})")
    elif intent != "daily_briefing" and "feedback" in domain_set and "feedbackSummary" in snapshot:
        fb = snapshot["feedbackSummary"] or {}
        lines.append("### Đánh giá hài lòng khách hàng")
        lines.append(
            f"- Tổng: **{fb.get('total_feedback', 0)}** lượt • "
            f"Trung bình: **{fb.get('avg_rating') or 'chưa có'}/5** • "
            f"Đánh giá ≤ 3★: **{fb.get('low_rating_count', 0)}**"
        )
        for item in (snapshot.get("recentFeedback") or [])[:4]:
            lines.append(
                f"- **{item.get('rating')}★** — {item.get('customer_display_name')} "
                f"(KT {item.get('technician_name')}): {item.get('comment') or 'Không có ghi chú'}"
            )
    else:
        lines.append(
            f"- **Nhân sự hoạt động:** **{overview.get('active_admins', 0)}** Admin, "
            f"**{overview.get('active_sales', 0)}** Sale, "
            f"**{overview.get('active_technicians', 0)}** Kỹ thuật, "
            f"**{overview.get('active_customers', 0)}** Khách hàng."
        )
        lines.append(
            f"- **Lead:** **{overview.get('total_leads', 0)}** tổng "
            f"(**{overview.get('unassigned_leads', 0)}** chưa giao), "
            f"**{overview.get('pending_registrations', 0)}** đăng ký chờ duyệt."
        )
        lines.append(
            f"- **Dự án & HĐ:** **{overview.get('active_projects', 0)}** đang chạy, "
            f"**{overview.get('completed_projects', 0)}** hoàn thành, "
            f"**{overview.get('signed_contracts', 0)}** HĐ đã ký, "
            f"**{overview.get('pending_contract_requests', 0)}** YC duyệt HĐ."
        )
        lines.append(
            f"- **Lịch & Bảo trì:** **{overview.get('upcoming_maintenance_7d', 0)}** lịch 7 ngày, "
            f"**{overview.get('overdue_maintenance', 0)}** quá hạn, "
            f"**{overview.get('open_issues', 0)}** phát sinh mở."
        )

    if snapshot.get("pendingLocationReviews") and (
        intent == "daily_briefing" or "approvals" not in domain_set
    ):
        for item in snapshot["pendingLocationReviews"][:2]:
            dist = item.get("distance_meters") or "?"
            lines.append(
                f"- **GPS chờ duyệt:** {item.get('owner_full_name')} "
                f"(KT {item.get('technician_name')}, lệch **{dist}m**)"
            )
    if alerts:
        lines.append("")
        lines.append("### Cảnh báo cần ưu tiên")
        for alert in alerts:
            lines.append(f"- {alert['label']}: **{alert['count']}**")
    return "\n".join(lines)


# Xây dựng prompt siêu gọn (~150 ký tự) để Ollama nhận xét điều hành nhanh ~1.5s, không lặp số.
def build_commentary_prompt(
    alerts: list[dict[str, Any]],
    question: str,
    *,
    context_note: str | None = None,
) -> tuple[str, str]:
    emotion = detect_boss_emotion(question)
    mood = {
        "stressed": "Sếp đang lo/mệt: trấn an nhẹ trước.",
        "happy": "Sếp đang vui: cảm ơn lễ phép.",
        "neutral": "Giọng lễ phép, tận tụy.",
    }[emotion]
    alert_brief = (
        ", ".join(f"{a['label']} ({a['count']})" for a in alerts[:3])
        if alerts
        else "hệ thống ổn định, không có tồn đọng"
    )
    sys_prompt = (
        "Bạn là trợ lý Meta Lift. Viết đúng 1-2 câu tiếng Việt ngắn gọn gợi ý Sếp nên ưu tiên gì. "
        "Xưng 'em', gọi 'Sếp', cấm dùng 'tôi'/'bạn'/tiếng Anh/Trung. "
        f"KHÔNG lặp lại toàn bộ bảng số liệu. Kết thúc bằng câu hỏi có 'ạ?'. {mood}"
    )
    extra = f" Ghi chú: {context_note.strip()[:160]}." if context_note else ""
    user_prompt = f"Câu hỏi Sếp: {question[:140]}. Tình trạng chính: {alert_brief}.{extra}"
    return sys_prompt, user_prompt


# Chuẩn hóa ngắn phần nhận xét AI ghép dưới báo cáo số liệu chính xác.
def normalize_commentary_text(
    raw: str,
    alerts: list[dict[str, Any]],
    *,
    question: str = "",
) -> str:
    cleaned = sanitize_vietnamese_pronouns(raw.strip())
    if not cleaned or contains_cjk(cleaned):
        if alerts:
            top = alerts[0]
            return (
                f"Dạ em gợi ý Sếp ưu tiên xử lý **{top['label']} ({top['count']})** trước "
                "bằng cách chạm vào thẻ hành động bên dưới ạ. Sếp cần em soi sâu hơn mục nào ạ?"
            )
        return (
            "Dạ hiện hệ thống đang rất ổn định ạ! Sếp có muốn em kiểm tra thêm "
            "**hiệu suất Sale** hay **hợp đồng & tài chính** không ạ?"
        )
    if not cleaned.casefold().startswith("dạ"):
        cleaned = "Dạ " + cleaned[0].lower() + cleaned[1:] if len(cleaned) > 1 else "Dạ " + cleaned
    if "?" not in cleaned:
        cleaned = cleaned.rstrip(". ") + ". Sếp cần em hỗ trợ thêm mục nào nữa không ạ?"
    _ = question
    return cleaned


# Xây dựng system prompt siêu gọn (tối ưu cho CPU dev3), chuẩn lễ phép em/Sếp và đúng ý định.
def build_system_prompt(
    snapshot: dict[str, Any],
    question: str = "",
    *,
    intent: str = "domain_query",
    alerts: list[dict[str, Any]] | None = None,
    context_note: str | None = None,
) -> str:
    emotion = detect_boss_emotion(question)
    emotion_hint = {
        "stressed": "Sếp đang lo/mệt: trấn an nhẹ, đồng cảm chân thành rồi trả lời gọn.",
        "happy": "Sếp đang vui/khen: cảm ơn lễ phép, khiêm tốn và niềm nở.",
        "neutral": "Thái độ niềm nở, tận tụy, chuyên nghiệp.",
    }[emotion]

    if intent == "greeting_smalltalk":
        return (
            "Bạn là Trợ lý AI tận tụy của Sếp tại công ty thang máy Meta Lift.\n"
            "Bắt buộc:\n"
            "- Chỉ tiếng Việt tự nhiên; tuyệt đối không dùng tiếng Anh/Trung.\n"
            "- Luôn xưng 'em', gọi 'Sếp', không bao giờ dùng 'tôi' hoặc 'bạn'.\n"
            "- Mở đầu bằng 'Dạ thưa Sếp,' hoặc 'Dạ chào Sếp,', cuối câu có 'ạ' và hỏi thêm.\n"
            "- Tin nhắn xã giao: đáp ngắn 1-2 câu vui vẻ, KHÔNG liệt kê số liệu DB.\n"
            f"- {emotion_hint}"
        )

    digest = build_vietnamese_fact_digest(snapshot, alerts or [], context_note=context_note)
    return (
        "Bạn là Trợ lý điều hành AI của Sếp tại Meta Lift (chỉ đọc DB, KHÔNG bịa số).\n"
        "Bắt buộc:\n"
        "- Chỉ tiếng Việt tự nhiên; tuyệt đối không dùng tiếng Anh/Trung.\n"
        "- Luôn xưng 'em', gọi 'Sếp', cấm dùng 'tôi'/'bạn'. Mở đầu bằng 'Dạ thưa Sếp,'.\n"
        "- Trình bày ngắn gọn bằng gạch đầu dòng, in đậm con số quan trọng (**12**), "
        "gợi ý 1 việc ưu tiên nên làm trước và kết thúc bằng 1 câu hỏi hỗ trợ thêm ạ.\n"
        f"- {emotion_hint}\n"
        f"Dữ liệu thực từ hệ thống:\n{digest}"
    )


# Tạo dữ liệu briefing tức thì (không gọi LLM) cho trạng thái mở đầu và thanh KPI sống.
def build_briefing_payload(
    db: Session,
    settings: Settings,
    now_ict: datetime,
) -> dict[str, Any]:
    snapshot, _sources, alerts = read_readonly_snapshot(db, ["overview"])
    ov = snapshot.get("overview") or {}
    hour = now_ict.hour
    if hour < 11:
        greeting = "Chào buổi sáng Sếp"
    elif hour < 14:
        greeting = "Chào buổi trưa Sếp"
    elif hour < 18:
        greeting = "Chào buổi chiều Sếp"
    else:
        greeting = "Chào buổi tối Sếp"

    pending_total = (
        int(ov.get("pending_registrations") or 0)
        + int(ov.get("pending_contract_requests") or 0)
        + int(ov.get("pending_location_reviews") or 0)
        + int(ov.get("pending_schedule_changes") or 0)
    )
    if alerts:
        subtitle = (
            f"Em vừa rà soát nhanh: hiện có {len(alerts)} nhóm cần Sếp lưu tâm. "
            "Sếp muốn em phân tích mục nào trước ạ?"
        )
    else:
        subtitle = (
            "Hệ thống Meta Lift đang vận hành rất ổn định ạ. "
            "Sếp cần em tra cứu hay tổng hợp báo cáo nào ngay bây giờ?"
        )

    metrics = [
        {
            "key": "active_projects",
            "label": "Dự án đang chạy",
            "value": str(int(ov.get("active_projects") or 0)),
            "kind": "info",
            "route": "/admin/projects",
            "prompt": "Tiến độ các dự án đang thi công",
        },
        {
            "key": "pending_approvals",
            "label": "Hạng mục chờ duyệt",
            "value": str(pending_total),
            "kind": "warning" if pending_total > 0 else "success",
            "route": "/admin/location-reviews"
            if int(ov.get("pending_location_reviews") or 0) > 0
            else "/admin/leads",
            "prompt": "Các hạng mục nào đang chờ Sếp duyệt?",
        },
        {
            "key": "unassigned_leads",
            "label": "Lead chưa giao",
            "value": str(int(ov.get("unassigned_leads") or 0)),
            "kind": "warning" if int(ov.get("unassigned_leads") or 0) > 0 else "neutral",
            "route": "/admin/leads",
            "prompt": "Liệt kê Lead chưa phân công cho Sale",
        },
        {
            "key": "overdue_maintenance",
            "label": "Bảo trì quá hạn",
            "value": str(int(ov.get("overdue_maintenance") or 0)),
            "kind": "error" if int(ov.get("overdue_maintenance") or 0) > 0 else "success",
            "route": "/admin/projects",
            "prompt": "Lịch bảo trì nào đang quá hạn?",
        },
    ]

    suggested: list[dict[str, str]] = [
        {
            "title": "Tổng quan hôm nay",
            "subtitle": "Nhân sự, dự án, lead và điểm cần ưu tiên",
            "prompt": "Tổng quan hệ thống hôm nay",
            "scope": "all",
            "icon": "summary",
        }
    ]
    if int(ov.get("pending_location_reviews") or 0) > 0:
        suggested.append(
            {
                "title": f"Kiểm tra {ov['pending_location_reviews']} check-in GPS",
                "subtitle": "Rà soát kỹ thuật check-in lệch vị trí",
                "prompt": "Chi tiết check-in GPS chờ xét duyệt",
                "scope": "approvals",
                "icon": "location",
            }
        )
    if int(ov.get("pending_registrations") or 0) > 0 or int(ov.get("unassigned_leads") or 0) > 0:
        suggested.append(
            {
                "title": "Khách đăng ký & Lead mới",
                "subtitle": (
                    f"{ov.get('pending_registrations', 0)} chờ duyệt • "
                    f"{ov.get('unassigned_leads', 0)} chưa phân công"
                ),
                "prompt": "Khách tự đăng ký mới và Lead chưa phân công",
                "scope": "leads",
                "icon": "leads",
            }
        )
    if (
        int(ov.get("overdue_maintenance") or 0) > 0
        or int(ov.get("upcoming_maintenance_7d") or 0) > 0
    ):
        suggested.append(
            {
                "title": "Lịch bảo trì & Khảo sát",
                "subtitle": (
                    f"{ov.get('overdue_maintenance', 0)} quá hạn • "
                    f"{ov.get('upcoming_maintenance_7d', 0)} trong 7 ngày"
                ),
                "prompt": "Lịch bảo trì nào đang quá hạn hoặc sắp tới?",
                "scope": "maintenance",
                "icon": "schedule",
            }
        )
    suggested.extend(
        [
            {
                "title": "Hiệu suất đội Sale",
                "subtitle": "Lead đang chăm sóc, hợp đồng đã ký và trễ lịch",
                "prompt": "Hiệu suất chăm sóc của đội Sale",
                "scope": "sales",
                "icon": "sales",
            },
            {
                "title": "Hợp đồng & Tài chính",
                "subtitle": "Tổng HĐ đã ký, thực thu và báo giá chờ duyệt",
                "prompt": "Tình hình hợp đồng và đối soát tài chính",
                "scope": "finance",
                "icon": "finance",
            },
        ]
    )

    ai_status = check_ollama_health(settings)
    return {
        "greeting": greeting,
        "subtitle": subtitle,
        "generatedAt": now_ict.isoformat(),
        "aiStatus": ai_status,
        "metrics": metrics,
        "alerts": alerts[:5],
        "suggestedPrompts": suggested[:5],
    }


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
