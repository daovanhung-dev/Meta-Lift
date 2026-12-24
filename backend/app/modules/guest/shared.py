"""Tiện ích dùng chung cho các API Guest."""

from datetime import datetime
from typing import Annotated, Any
from uuid import UUID

from fastapi.responses import JSONResponse
from pydantic import AfterValidator
from sqlalchemy.orm import Session

from app.core.config import Settings
from app.core.database import execute_query, query_many, query_one
from app.core.responses import ApiResponse, error_response, success_response


# Từ chối thời điểm không có UTC offset để truy vấn không lệ thuộc timezone máy chủ.
def _require_datetime_offset(value: datetime) -> datetime:
    if value.tzinfo is None or value.utcoffset() is None:
        raise ValueError("Thời điểm cần có UTC offset theo API contract.")
    return value


OffsetDateTime = Annotated[datetime, AfterValidator(_require_datetime_offset)]


# Trả metadata phân trang theo cấu trúc API Guest.
def page_meta(page: int, page_size: int, total: int) -> dict[str, dict[str, int]]:
    total_pages = (total + page_size - 1) // page_size if total else 0
    return {
        "pagination": {
            "page": page,
            "pageSize": page_size,
            "totalItems": total,
            "totalPages": total_pages,
        }
    }


# Chạy truy vấn danh sách và count dùng cùng bộ lọc.
def list_page(
    db: Session,
    *,
    rows_sql: str,
    count_sql: str,
    params: dict[str, Any],
    page: int,
    page_size: int,
    settings: Settings,
    message: str,
) -> ApiResponse:
    total_row = query_one(db, count_sql, params)
    total = int(total_row["total"]) if total_row else 0
    rows = query_many(
        db,
        rows_sql,
        {**params, "limit": page_size, "offset": (page - 1) * page_size},
    )
    return success_response(
        message=message if rows else "Không có bản ghi phù hợp.",
        data=rows,
        meta=page_meta(page, page_size, total),
        settings=settings,
    )


# Kiểm tra CustomerProjectLink theo userId lấy từ token.
def has_project_link(db: Session, project_id: UUID, customer_id: UUID) -> bool:
    row = query_one(
        db,
        """SELECT 1 AS linked FROM metalift.project_customer_links
           WHERE project_id = :project_id AND customer_account_id = :customer_id""",
        {"project_id": project_id, "customer_id": customer_id},
    )
    return row is not None


# Kiểm tra site thực sự thuộc Project liên kết.
def site_belongs_to_project(db: Session, project_id: UUID, site_id: UUID) -> bool:
    row = query_one(
        db,
        "SELECT 1 AS belongs FROM metalift.sites WHERE id = :site_id AND project_id = :project_id",
        {"project_id": project_id, "site_id": site_id},
    )
    return row is not None


# Che số điện thoại theo quy tắc dùng chung trong response Customer.
def mask_phone(phone: str) -> str:
    if len(phone) <= 6:
        return "*" * len(phone)
    return f"{phone[:4]}{'*' * (len(phone) - 6)}{phone[-2:]}"


# Ghi audit không kèm OTP, password hoặc payload nhạy cảm.
def audit_guest_action(
    db: Session,
    *,
    actor_id: UUID,
    actor_role: str,
    action: str,
    entity_type: str,
    entity_id: UUID,
) -> None:
    execute_query(
        db,
        """INSERT INTO metalift.audit_events
           (actor_id, actor_role, action, entity_type, entity_id)
           VALUES (:actor_id, :actor_role, :action, :entity_type, :entity_id)""",
        {
            "actor_id": actor_id,
            "actor_role": actor_role,
            "action": action,
            "entity_type": entity_type,
            "entity_id": entity_id,
        },
    )


# Tạo thông báo in-app cho lịch khảo sát đầu tiên nếu Customer đã liên kết.
def enqueue_initial_survey_notifications(
    db: Session,
    *,
    project_id: UUID,
    schedule_id: UUID | None = None,
    settings: Settings,
) -> None:
    execute_query(
        db,
        """INSERT INTO metalift.guest_notifications
           (recipient_user_id, kind, message, reference_type, reference_id)
           SELECT pcl.customer_account_id, 'INITIAL_SURVEY_SCHEDULED',
                  :message,
                  'VISIT_SCHEDULE', vs.id
           FROM metalift.project_customer_links pcl
           JOIN metalift.visit_schedules vs ON vs.project_id = pcl.project_id
           WHERE pcl.project_id = :project_id
             AND vs.purpose = 'INITIAL_SURVEY'
             AND vs.status = 'SCHEDULED'
             AND (CAST(:schedule_id AS UUID) IS NULL OR vs.id = :schedule_id)
           ON CONFLICT (recipient_user_id, kind, reference_type, reference_id) DO NOTHING""",
        {
            "project_id": project_id,
            "schedule_id": schedule_id,
            "message": settings.constants.guest_initial_survey_notification_message,
        },
    )


# Trả lỗi 404 đồng nhất khi resource vắng mặt hoặc ngoài phạm vi Customer.
def not_found(settings: Settings) -> JSONResponse:
    return error_response(
        status_code=404,
        business_code=settings.constants.resource_not_found,
        message="Không tìm thấy tài nguyên.",
        settings=settings,
    )
