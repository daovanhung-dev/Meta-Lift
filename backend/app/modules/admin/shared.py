"""Dependency và helper dùng chung trong module Admin."""

import hashlib
import hmac
import json
from datetime import datetime
from typing import Annotated, Any
from uuid import UUID

from fastapi import Depends, Request
from fastapi.encoders import jsonable_encoder
from fastapi.responses import JSONResponse
from pydantic import AfterValidator
from sqlalchemy.orm import Session

from app.core.config import Settings
from app.core.database import execute_query, query_many, query_one
from app.core.responses import ApiResponse, ErrorDetail, error_response, success_response
from app.core.security.authorization import (
    AuthenticatedPrincipal,
    AuthenticationError,
    get_active_admin,
)
from app.modules.admin import shared_query as query


# Từ chối thời điểm thiếu offset để bộ lọc và lịch không phụ thuộc timezone máy chủ.
def _require_datetime_offset(value: datetime) -> datetime:
    if value.tzinfo is None or value.utcoffset() is None:
        raise ValueError("Thời điểm cần có UTC offset theo API contract.")
    return value


OffsetDateTime = Annotated[datetime, AfterValidator(_require_datetime_offset)]


# Trả lỗi permission khi endpoint chỉ dành cho Admin toàn cục.
def get_global_admin(
    request: Request,
    principal: Annotated[AuthenticatedPrincipal, Depends(get_active_admin)],
) -> AuthenticatedPrincipal:
    settings: Settings = request.app.state.settings
    if principal.admin_scope != "GLOBAL":
        raise AuthenticationError(
            403,
            settings.constants.permission_denied,
            "Endpoint này yêu cầu adminScope GLOBAL.",
        )
    return principal


# Tính offset và metadata phân trang theo chuẩn response chung.
def _page_meta(page: int, page_size: int, total: int) -> dict[str, dict[str, int]]:
    total_pages = (total + page_size - 1) // page_size if total else 0
    return {
        "pagination": {
            "page": page,
            "pageSize": page_size,
            "total": total,
            "totalPages": total_pages,
        }
    }


# Tạo lỗi 404 theo mã resource chuẩn trong response envelope.
def _resource_not_found(settings: Settings) -> JSONResponse:
    return error_response(
        status_code=404,
        business_code=settings.constants.resource_not_found,
        message="Không tìm thấy tài nguyên.",
        settings=settings,
    )


# Tạo lỗi xung đột cho trạng thái hiện tại của resource.
def _resource_state_conflict(settings: Settings) -> JSONResponse:
    return error_response(
        status_code=409,
        business_code=settings.constants.resource_state_conflict,
        message="Trạng thái hiện tại không cho phép thao tác này.",
        settings=settings,
    )


# Tạo lỗi xung đột resource khi một bản ghi duy nhất đã có.
def _resource_conflict(settings: Settings) -> JSONResponse:
    return error_response(
        status_code=409,
        business_code=settings.constants.resource_conflict,
        message="Tài nguyên đang có thay đổi xung đột.",
        settings=settings,
    )


# Chạy truy vấn danh sách và đếm tổng theo cùng một bộ lọc.
def _list_response(
    db: Session,
    *,
    rows_sql: str,
    count_sql: str,
    params: dict[str, object],
    page: int,
    page_size: int,
    settings: Settings,
) -> ApiResponse:
    total_row = query_one(db, count_sql, params)
    total = int(total_row["total"]) if total_row else 0
    rows = query_many(
        db,
        rows_sql,
        {**params, "limit": page_size, "offset": (page - 1) * page_size},
    )
    return success_response(
        message="Lấy danh sách thành công." if rows else "Không có bản ghi phù hợp.",
        data=rows,
        meta=_page_meta(page, page_size, total),
        settings=settings,
    )


# Chèn audit event trong transaction đang ghi resource nghiệp vụ.
def _audit(
    db: Session,
    *,
    actor_id: UUID,
    action: str,
    entity_type: str,
    entity_id: UUID,
    reason: str | None = None,
) -> None:
    execute_query(
        db,
        query.SQL_001,
        {
            "actor_id": actor_id,
            "action": action,
            "entity_type": entity_type,
            "entity_id": entity_id,
            "reason": reason,
        },
    )


# Xác nhận Sale thuộc phạm vi của caller quản lý.
def _sale_scope_error(
    principal: AuthenticatedPrincipal,
    sale_id: UUID,
    settings: Settings,
) -> JSONResponse | None:
    if principal.admin_scope == "SALES_MANAGER" and sale_id not in principal.managed_sale_ids:
        return error_response(
            status_code=403,
            business_code=settings.constants.admin_scope_denied,
            message="Sale nằm ngoài phạm vi được giao.",
            settings=settings,
        )
    return None


# Tạo JSON mô tả assignment từ bản ghi lịch sử và tên Technician.
def _assignment_resource(row: dict[str, object] | None) -> dict[str, object] | None:
    if row is None:
        return None
    return {
        "assignmentId": row["assignmentId"],
        "requestId": row["requestId"],
        "projectId": row["projectId"],
        "technician": {
            "technicianId": row["technicianId"],
            "displayName": row["technicianName"],
        },
        "assignedBy": row["assignedBy"],
        "assignedAt": row["assignedAt"],
        "status": row["status"],
        "reason": row["reason"],
    }


# Kiểm tra header Idempotency-Key theo giới hạn ký tự trong API contract.
def _validate_idempotency_key(
    key: str | None,
    settings: Settings,
) -> JSONResponse | None:
    if key is not None and 1 <= len(key) <= 128 and all(0x21 <= ord(char) <= 0x7E for char in key):
        return None
    return error_response(
        status_code=400,
        business_code=settings.constants.idempotency_key_required,
        message="Thiếu hoặc sai Idempotency-Key.",
        errors=[
            ErrorDetail(
                field="Idempotency-Key",
                code=settings.constants.idempotency_key_required,
                message="Gửi key duy nhất gồm 1 đến 128 ký tự ASCII hiển thị.",
            )
        ],
        settings=settings,
    )


# Khóa payload command bằng purpose key và giữ response cũ khi retry.
def _command_start(
    db: Session,
    actor_id: UUID,
    operation: str,
    idempotency_key: str,
    payload: dict[str, object],
    settings: Settings,
) -> dict[str, Any] | JSONResponse | None:
    canonical = json.dumps(payload, ensure_ascii=False, sort_keys=True, separators=(",", ":"))
    pepper = settings.refresh_token_pepper.get_secret_value().encode("utf-8")
    purpose_key = hmac.new(
        pepper,
        f"metalift-idempotency:{operation}:v1".encode(),
        hashlib.sha256,
    ).digest()
    request_hash = hmac.new(purpose_key, canonical.encode("utf-8"), hashlib.sha256).hexdigest()
    execute_query(
        db,
        query.SQL_002,
        {"actor_id": actor_id},
    )
    inserted = query_one(
        db,
        query.SQL_003,
        {
            "actor_id": actor_id,
            "operation": operation,
            "idempotency_key": idempotency_key,
            "request_hash": request_hash,
            "ttl_hours": settings.constants.idempotency_ttl_hours,
        },
    )
    if inserted is not None:
        return None
    existing = query_one(
        db,
        query.SQL_004,
        {"actor_id": actor_id, "operation": operation, "idempotency_key": idempotency_key},
    )
    if existing is None:
        raise RuntimeError("Không đọc được bản ghi Idempotency-Key đã tồn tại.")
    if not hmac.compare_digest(existing["request_hash"], request_hash):
        return error_response(
            status_code=409,
            business_code=settings.constants.idempotency_conflict,
            message="Idempotency-Key đã được dùng với request khác.",
            settings=settings,
        )
    if existing["response_data"] is None or existing["response_status"] is None:
        return error_response(
            status_code=409,
            business_code=settings.constants.resource_conflict,
            message="Command cùng Idempotency-Key đang được xử lý.",
            settings=settings,
        )
    return existing


# Lưu business code, payload và HTTP status để command retry nhận cùng kết quả.
def _command_complete(
    db: Session,
    actor_id: UUID,
    operation: str,
    idempotency_key: str,
    started: object,
    business_code: str,
    data: object,
    response_status: int,
) -> None:
    result = execute_query(
        db,
        query.SQL_005,
        {
            "actor_id": actor_id,
            "operation": operation,
            "idempotency_key": idempotency_key,
            "response_status": response_status,
            "response_data": json.dumps(
                {"businessCode": business_code, "data": jsonable_encoder(data)},
                ensure_ascii=False,
                separators=(",", ":"),
            ),
        },
    )
    if result.scalar_one_or_none() is None:
        raise RuntimeError("Không lưu được kết quả idempotency của command.")


# Khôi phục envelope thành công đã lưu với code và status ban đầu.
def _replayed_response(record: dict[str, Any], settings: Settings) -> JSONResponse:
    stored = record["response_data"]
    response = success_response(
        business_code=stored["businessCode"],
        data=stored["data"],
        settings=settings,
    )
    return JSONResponse(status_code=record["response_status"], content=jsonable_encoder(response))


# Trả thông tin khách đầy đủ và lịch sử quyết định một yêu cầu hợp đồng.
def _contract_detail(db: Session, request_id: UUID) -> dict[str, object] | None:
    row = query_one(
        db,
        query.SQL_008,
        {"request_id": request_id},
    )
    return row


# Tải schedule cùng các thuộc tính contract dùng ở response Admin.
def _schedule_resource(db: Session, schedule_id: UUID) -> dict[str, object] | None:
    return query_one(
        db,
        query.SQL_009,
        {"schedule_id": schedule_id},
    )


# Tải summary schedule change kèm thông tin requester.
def _schedule_change_summary(db: Session, request_id: UUID) -> dict[str, object] | None:
    return query_one(
        db,
        query.SQL_010,
        {"request_id": request_id},
    )
