"""Tiện ích chung cho các API Kỹ thuật chỉ đọc và cập nhật hồ sơ."""

from collections.abc import Mapping
from datetime import datetime
from typing import Annotated
from uuid import UUID

from fastapi.responses import JSONResponse
from pydantic import AfterValidator
from sqlalchemy.orm import Session

from app.core.config import Settings
from app.core.database import query_many, query_one
from app.core.responses import ApiResponse, error_response, success_response


# Từ chối thời điểm không có offset để mọi bộ lọc dùng đúng mốc thời gian.
def require_datetime_offset(value: datetime) -> datetime:
    if value.tzinfo is None or value.utcoffset() is None:
        raise ValueError("Thời điểm cần có UTC offset theo API contract.")
    return value


OffsetDateTime = Annotated[datetime, AfterValidator(require_datetime_offset)]


# Tạo metadata phân trang theo cấu trúc response chung của API.
def page_meta(page: int, page_size: int, total: int) -> dict[str, dict[str, int]]:
    return {
        "pagination": {
            "page": page,
            "pageSize": page_size,
            "total": total,
            "totalPages": (total + page_size - 1) // page_size if total else 0,
        }
    }


# Chạy truy vấn danh sách và đếm theo cùng bộ lọc, rồi dựng envelope chuẩn.
def list_response(
    db: Session,
    *,
    rows_sql: str,
    count_sql: str,
    params: Mapping[str, object],
    page: int,
    page_size: int,
    settings: Settings,
    message: str,
) -> ApiResponse:
    count_row = query_one(db, count_sql, dict(params))
    total = int(count_row["total"]) if count_row else 0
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


# Kiểm tra Project tồn tại và caller đã từng hoặc đang được phân công.
def project_read_access(
    db: Session,
    project_id: UUID,
    technician_id: UUID,
    settings: Settings,
) -> tuple[dict[str, object] | None, JSONResponse | None]:
    project = query_one(
        db,
        "SELECT id FROM metalift.projects WHERE id = :project_id",
        {"project_id": project_id},
    )
    if project is None:
        return None, error_response(
            status_code=404,
            business_code=settings.constants.resource_not_found,
            message="Không tìm thấy Project.",
            settings=settings,
        )
    assignment = query_one(
        db,
        """SELECT id, status FROM metalift.technical_assignments
           WHERE project_id = :project_id AND technician_id = :technician_id
           ORDER BY assigned_at DESC, id DESC LIMIT 1""",
        {"project_id": project_id, "technician_id": technician_id},
    )
    if assignment is None:
        return None, error_response(
            status_code=403,
            business_code=settings.constants.admin_scope_denied,
            message="Project không thuộc phạm vi phân công của Kỹ thuật hiện tại.",
            settings=settings,
        )
    return {**project, **assignment}, None


# Trả lỗi khi from nằm sau to theo quy ước query chung.
def invalid_date_range(settings: Settings) -> JSONResponse:
    return error_response(
        status_code=400,
        business_code=settings.constants.invalid_query,
        message="Tham số from không được sau to.",
        settings=settings,
    )
