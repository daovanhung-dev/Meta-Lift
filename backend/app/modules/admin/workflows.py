"""Các route điều hành Admin trên dữ liệu nghiệp vụ và schema phụ trợ."""

import hashlib
import hmac
import json
from datetime import UTC, datetime, timedelta
from typing import Annotated, Any, Literal
from uuid import UUID
from zoneinfo import ZoneInfo

from fastapi import APIRouter, Depends, Header, Path, Query, Request
from fastapi.encoders import jsonable_encoder
from fastapi.responses import JSONResponse
from pydantic import AfterValidator, BaseModel, ConfigDict, Field, model_validator
from sqlalchemy.exc import IntegrityError
from sqlalchemy.orm import Session

from app.core.config import Settings
from app.core.database import execute_query, get_db, query_many, query_one
from app.core.responses import ApiResponse, ErrorDetail, error_response, success_response
from app.core.security.authorization import (
    AuthenticatedPrincipal,
    AuthenticationError,
    get_active_admin,
)

router = APIRouter(prefix="/admin", tags=["admin"])


# Từ chối thời điểm thiếu offset để bộ lọc và lịch không phụ thuộc timezone máy chủ.
def _require_datetime_offset(value: datetime) -> datetime:
    if value.tzinfo is None or value.utcoffset() is None:
        raise ValueError("Thời điểm cần có UTC offset theo API contract.")
    return value


OffsetDateTime = Annotated[datetime, AfterValidator(_require_datetime_offset)]


# Kiểm tra request contract decision và điều kiện bắt buộc của trường lý do.
class ContractDecisionRequest(BaseModel):
    model_config = ConfigDict(extra="forbid")

    decision: Literal["APPROVE", "REJECT", "REQUEST_CHANGES"]
    reason: str | None = Field(default=None, max_length=4000)

    # Chuẩn hóa lý do để command ghi giá trị nhất quán.
    @model_validator(mode="after")
    def normalize_reason(self) -> "ContractDecisionRequest":
        if self.reason is not None:
            self.reason = self.reason.strip() or None
        return self


# Kiểm tra technician và lý do khi thay người phụ trách dự án.
class AssignmentCommand(BaseModel):
    model_config = ConfigDict(extra="forbid")

    technicianId: UUID
    reason: str | None = Field(default=None, max_length=4000)


# Mô tả lịch thay thế được yêu cầu khi Admin duyệt đổi lịch.
class ReplacementSchedule(BaseModel):
    model_config = ConfigDict(extra="forbid")

    scheduledAt: OffsetDateTime | None = None
    purpose: Literal["INITIAL_SURVEY", "PIT", "CONSTRUCTION_CHECK"] | None = None

    # Để service trả business code schedule cho các trường lịch còn thiếu.
    @model_validator(mode="after")
    def retain_partial_schedule(self) -> "ReplacementSchedule":
        return self


# Kiểm tra command duyệt, từ chối hoặc yêu cầu hủy lịch.
class ScheduleDecisionRequest(BaseModel):
    model_config = ConfigDict(extra="forbid")

    decision: Literal["APPROVE", "REJECT"]
    reason: str | None = Field(default=None, max_length=4000)
    replacementSchedule: ReplacementSchedule | None = None

    # Không nhận lịch thay thế với lệnh từ chối theo contract.
    @model_validator(mode="after")
    def reject_unexpected_replacement(self) -> "ScheduleDecisionRequest":
        if self.decision == "REJECT" and self.replacementSchedule is not None:
            raise ValueError("Không gửi replacementSchedule khi từ chối.")
        return self


# Kiểm tra quyết định duyệt ngoại lệ GPS.
class LocationDecisionRequest(BaseModel):
    model_config = ConfigDict(extra="forbid")

    decision: Literal["APPROVE", "REJECT", "OVERRIDE"]
    reason: str | None = Field(default=None, max_length=4000)


# Kiểm tra chỉ thị Admin có nội dung hiển thị được.
class AdminInstructionCommand(BaseModel):
    model_config = ConfigDict(extra="forbid")

    content: str = Field(max_length=20000)

    # Chuẩn hóa khoảng trắng và từ chối nội dung rỗng.
    @model_validator(mode="after")
    def normalize_content(self) -> "AdminInstructionCommand":
        self.content = self.content.strip()
        return self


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
        """
        INSERT INTO metalift.audit_events
            (actor_id, actor_role, action, entity_type, entity_id, occurred_at, reason)
        VALUES (:actor_id, 'ADMIN', :action, :entity_type, :entity_id,
            clock_timestamp(), :reason)
        """,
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


# Trả session Admin cùng scope, Sale được giao và quyền hiển thị.
@router.get("/session", response_model=ApiResponse)
def admin_session(
    request: Request,
    principal: Annotated[AuthenticatedPrincipal, Depends(get_active_admin)],
    db: Annotated[Session, Depends(get_db)],
) -> ApiResponse:
    settings: Settings = request.app.state.settings
    account = query_one(
        db,
        "SELECT display_name FROM metalift.user_accounts WHERE id = :id",
        {"id": principal.user_id},
    )
    permissions = ["admin:read", "sales:read"]
    if principal.admin_scope == "GLOBAL":
        permissions.append("project:assign")
    return success_response(
        data={
            "adminId": principal.user_id,
            "displayName": account["display_name"] if account else "",
            "role": "Admin",
            "adminScope": principal.admin_scope,
            "managedSaleIds": list(principal.managed_sale_ids),
            "permissions": permissions,
        },
        settings=settings,
    )


# Tổng hợp số lượng công việc đang chờ và thông báo chưa đọc.
@router.get("/overview", response_model=ApiResponse)
def admin_overview(
    request: Request,
    principal: Annotated[AuthenticatedPrincipal, Depends(get_global_admin)],
    db: Annotated[Session, Depends(get_db)],
) -> ApiResponse:
    settings: Settings = request.app.state.settings
    counts = query_one(
        db,
        """
        SELECT
            (SELECT count(*) FROM metalift.contract_creation_requests
                WHERE status = 'PENDING') AS contracts,
            (SELECT count(*) FROM metalift.project_requests WHERE status = 'SUBMITTED') AS projects,
            (SELECT count(*) FROM metalift.schedule_change_requests
                WHERE status = 'PENDING') AS schedules,
            (SELECT count(*) FROM metalift.site_visits
                WHERE review_status = 'PENDING'
                    AND (gps_status = 'MISSING' OR distance_meters > 50)) AS locations,
            (SELECT count(*) FROM metalift.ai_instruction_requests
                WHERE status = 'WAITING') AS instructions,
            (SELECT count(*) FROM metalift.admin_notifications
                WHERE recipient_admin_id = :admin_id AND read_at IS NULL) AS notifications,
            clock_timestamp() AS as_of
        """,
        {"admin_id": principal.user_id},
    )
    if counts is None:
        raise RuntimeError("Truy vấn tổng quan không trả bản ghi kết quả.")
    return success_response(
        data={
            "pendingContractRequests": counts["contracts"],
            "pendingProjectRequests": counts["projects"],
            "pendingScheduleChangeRequests": counts["schedules"],
            "pendingLocationReviews": counts["locations"],
            "waitingAIInstructionRequests": counts["instructions"],
            "unreadNotifications": counts["notifications"],
            "asOf": counts["as_of"],
        },
        settings=settings,
    )


# Liệt kê Sale có lead, điểm chăm sóc và phân bố mức tiềm năng.
@router.get("/sales", response_model=ApiResponse)
def list_sales(
    request: Request,
    principal: Annotated[AuthenticatedPrincipal, Depends(get_active_admin)],
    db: Annotated[Session, Depends(get_db)],
    q: str | None = None,
    page: Annotated[int, Query(ge=1)] = 1,
    page_size: Annotated[int, Query(alias="pageSize", ge=1, le=100)] = 20,
) -> ApiResponse:
    settings: Settings = request.app.state.settings
    params: dict[str, object] = {"q": f"%{q.strip()}%" if q and q.strip() else None}
    if principal.admin_scope == "SALES_MANAGER":
        params["managed_ids"] = list(principal.managed_sale_ids)
        scope_filter = "a.id = ANY(:managed_ids) AND"
    else:
        scope_filter = ""
    where = f"""a.role = 'SALE' AND a.is_active = TRUE AND {scope_filter}
        (CAST(:q AS TEXT) IS NULL OR a.display_name ILIKE :q OR a.username ILIKE :q)"""
    from_sql = f"""
        FROM metalift.user_accounts a
        LEFT JOIN LATERAL (
            SELECT count(*) AS lead_count,
                count(*) FILTER (WHERE ci.potential = 'HOT') AS hot,
                count(*) FILTER (WHERE ci.potential = 'WARM') AS warm,
                count(*) FILTER (WHERE ci.potential = 'COOL') AS cool,
                count(*) FILTER (WHERE ci.potential = 'COLD') AS cold,
                count(*) FILTER (WHERE ci.potential = 'NOT_INTERESTED') AS not_interested,
                count(*) FILTER (WHERE ci.potential IS NULL) AS unknown,
                max(l.updated_at) AS last_activity
            FROM metalift.leads l
            LEFT JOIN LATERAL (
                SELECT potential FROM metalift.customer_insights
                WHERE lead_id = l.id ORDER BY analyzed_at DESC LIMIT 1
            ) ci ON TRUE
            WHERE l.sale_id = a.id
        ) leads ON TRUE
        LEFT JOIN LATERAL (
            SELECT count(*) AS evaluation_count, avg(score) AS average_score,
                max(evaluated_at) AS last_evaluated
            FROM metalift.care_evaluations WHERE sale_id = a.id
        ) evaluations ON TRUE
        WHERE {where}
    """
    rows_sql = f"""
        SELECT a.id AS "saleId", a.display_name AS "displayName",
            leads.lead_count AS "leadCount",
            evaluations.evaluation_count AS "careEvaluationCount",
            evaluations.average_score AS "averageCareScore",
            jsonb_build_object('HOT', leads.hot, 'WARM', leads.warm, 'COOL', leads.cool,
                'COLD', leads.cold, 'UNKNOWN', leads.unknown,
                'NOT_INTERESTED', leads.not_interested) AS "potentialCounts",
            GREATEST(leads.last_activity, evaluations.last_evaluated) AS "lastActivityAt"
        {from_sql}
        ORDER BY a.display_name, a.id LIMIT :limit OFFSET :offset
    """
    return _list_response(
        db,
        rows_sql=rows_sql,
        count_sql=f"SELECT count(*) AS total {from_sql}",
        params=params,
        page=page,
        page_size=page_size,
        settings=settings,
    )


# Liệt kê điểm chăm sóc và bằng chứng của một Sale được phép xem.
@router.get("/sales/{saleId}/care-evaluations", response_model=ApiResponse)
def list_care_evaluations(
    sale_id: Annotated[UUID, Path(alias="saleId")],
    request: Request,
    principal: Annotated[AuthenticatedPrincipal, Depends(get_active_admin)],
    db: Annotated[Session, Depends(get_db)],
    lead_id: Annotated[UUID | None, Query(alias="leadId")] = None,
    from_at: Annotated[OffsetDateTime | None, Query(alias="from")] = None,
    to_at: Annotated[OffsetDateTime | None, Query(alias="to")] = None,
    page: Annotated[int, Query(ge=1)] = 1,
    page_size: Annotated[int, Query(alias="pageSize", ge=1, le=100)] = 20,
) -> ApiResponse | JSONResponse:
    settings: Settings = request.app.state.settings
    scope_error = _sale_scope_error(principal, sale_id, settings)
    if scope_error:
        return scope_error
    sale = query_one(
        db,
        "SELECT id FROM metalift.user_accounts WHERE id = :sale_id AND role = 'SALE'",
        {"sale_id": sale_id},
    )
    if sale is None:
        return _resource_not_found(settings)
    params: dict[str, object] = {
        "sale_id": sale_id,
        "lead_id": lead_id,
        "from_at": from_at,
        "to_at": to_at,
    }
    where = """sale_id = :sale_id AND (CAST(:lead_id AS UUID) IS NULL OR lead_id = :lead_id)
        AND (CAST(:from_at AS TIMESTAMPTZ) IS NULL OR evaluated_at >= :from_at)
        AND (CAST(:to_at AS TIMESTAMPTZ) IS NULL OR evaluated_at <= :to_at)"""
    rows_sql = f"""
        SELECT id AS "evaluationId", sale_id AS "saleId", lead_id AS "leadId",
            score AS "score", max_score AS "maxScore", passed AS "passed",
            evaluated_at AS "evaluatedAt", criteria AS "criteria"
        FROM metalift.care_evaluations WHERE {where}
        ORDER BY evaluated_at DESC, id LIMIT :limit OFFSET :offset
    """
    return _list_response(
        db,
        rows_sql=rows_sql,
        count_sql=f"SELECT count(*) AS total FROM metalift.care_evaluations WHERE {where}",
        params=params,
        page=page,
        page_size=page_size,
        settings=settings,
    )


# Trả về trường danh sách yêu cầu hợp đồng, che CCCD và hỗ trợ bộ lọc.
def _contract_summary(db: Session, request_id: UUID) -> dict[str, object] | None:
    return query_one(
        db,
        """
        SELECT c.id AS "requestId", c.lead_id AS "leadId",
            jsonb_build_object('saleId', c.sale_id, 'displayName', a.display_name) AS sale,
            c.customer_name AS "customerName",
            concat('********', right(c.national_id, 4)) AS "nationalIdMasked",
            c.service_name AS "serviceName", c.status,
            c.submitted_at AS "submittedAt"
        FROM metalift.contract_creation_requests c
        JOIN metalift.user_accounts a ON a.id = c.sale_id
        WHERE c.id = :request_id
        """,
        {"request_id": request_id},
    )


# Liệt kê yêu cầu hợp đồng; mặc định chỉ hiển thị hàng đợi đang chờ.
@router.get("/contract-creation-requests", response_model=ApiResponse)
def list_contract_requests(
    request: Request,
    principal: Annotated[AuthenticatedPrincipal, Depends(get_global_admin)],
    db: Annotated[Session, Depends(get_db)],
    status: Literal["PENDING", "APPROVED", "REJECTED", "NEEDS_INFO"] = "PENDING",
    sale_id: Annotated[UUID | None, Query(alias="saleId")] = None,
    q: str | None = None,
    from_at: Annotated[OffsetDateTime | None, Query(alias="from")] = None,
    to_at: Annotated[OffsetDateTime | None, Query(alias="to")] = None,
    page: Annotated[int, Query(ge=1)] = 1,
    page_size: Annotated[int, Query(alias="pageSize", ge=1, le=100)] = 20,
) -> ApiResponse:
    settings: Settings = request.app.state.settings
    params: dict[str, object] = {
        "status": status,
        "sale_id": sale_id,
        "q": f"%{q.strip()}%" if q and q.strip() else None,
        "from_at": from_at,
        "to_at": to_at,
    }
    where = """c.status = :status
        AND (CAST(:sale_id AS UUID) IS NULL OR c.sale_id = :sale_id)
        AND (CAST(:q AS TEXT) IS NULL OR c.customer_name ILIKE :q OR c.service_name ILIKE :q
            OR a.display_name ILIKE :q)
        AND (CAST(:from_at AS TIMESTAMPTZ) IS NULL OR c.submitted_at >= :from_at)
        AND (CAST(:to_at AS TIMESTAMPTZ) IS NULL OR c.submitted_at <= :to_at)"""
    source = f"""FROM metalift.contract_creation_requests c
        JOIN metalift.user_accounts a ON a.id = c.sale_id WHERE {where}"""
    rows_sql = f"""
        SELECT c.id AS "requestId", c.lead_id AS "leadId",
            jsonb_build_object('saleId', c.sale_id, 'displayName', a.display_name) AS sale,
            c.customer_name AS "customerName",
            concat('********', right(c.national_id, 4)) AS "nationalIdMasked",
            c.service_name AS "serviceName", c.status,
            c.submitted_at AS "submittedAt"
        {source} ORDER BY c.submitted_at DESC, c.id LIMIT :limit OFFSET :offset
    """
    return _list_response(
        db,
        rows_sql=rows_sql,
        count_sql=f"SELECT count(*) AS total {source}",
        params=params,
        page=page,
        page_size=page_size,
        settings=settings,
    )


# Trả thông tin khách đầy đủ và lịch sử quyết định một yêu cầu hợp đồng.
def _contract_detail(db: Session, request_id: UUID) -> dict[str, object] | None:
    row = query_one(
        db,
        """
        SELECT c.id AS "requestId", c.lead_id AS "leadId",
            jsonb_build_object('saleId', c.sale_id, 'displayName', a.display_name) AS sale,
            c.customer_name AS "customerName",
            concat('********', right(c.national_id, 4)) AS "nationalIdMasked",
            c.service_name AS "serviceName", c.status,
            c.submitted_at AS "submittedAt",
            jsonb_build_object('fullName', c.customer_name, 'age', c.customer_age,
                'nationalId', c.national_id, 'address', c.customer_address,
                'serviceName', c.service_name) AS customer,
            jsonb_build_object('decision', c.decision, 'reason', c.reason,
                'decidedBy', c.decided_by, 'decidedAt', c.decided_at) AS decision
        FROM metalift.contract_creation_requests c
        JOIN metalift.user_accounts a ON a.id = c.sale_id
        WHERE c.id = :request_id
        """,
        {"request_id": request_id},
    )
    return row


# Đọc chi tiết request hợp đồng dành cho Admin toàn cục.
@router.get("/contract-creation-requests/{requestId}", response_model=ApiResponse)
def get_contract_request(
    request_id: Annotated[UUID, Path(alias="requestId")],
    request: Request,
    principal: Annotated[AuthenticatedPrincipal, Depends(get_global_admin)],
    db: Annotated[Session, Depends(get_db)],
) -> ApiResponse | JSONResponse:
    settings: Settings = request.app.state.settings
    resource = _contract_detail(db, request_id)
    if resource is None:
        return _resource_not_found(settings)
    return success_response(data=resource, settings=settings)


# Ghi quyết định hợp đồng một lần cùng audit và kết quả idempotency.
@router.post("/contract-creation-requests/{requestId}/decision", response_model=ApiResponse)
def decide_contract_request(
    request_id: Annotated[UUID, Path(alias="requestId")],
    payload: ContractDecisionRequest,
    request: Request,
    principal: Annotated[AuthenticatedPrincipal, Depends(get_global_admin)],
    db: Annotated[Session, Depends(get_db)],
    idempotency_key: Annotated[str | None, Header(alias="Idempotency-Key")] = None,
) -> ApiResponse | JSONResponse:
    settings: Settings = request.app.state.settings
    return _decide_contract_command(
        request_id, payload, db, principal, idempotency_key, settings
    )


# Áp dụng trạng thái hợp đồng, audit và idempotency atomically.
def _decide_contract_command(
    request_id: UUID,
    payload: ContractDecisionRequest,
    db: Session,
    principal: AuthenticatedPrincipal,
    idempotency_key: str | None,
    settings: Settings,
) -> ApiResponse | JSONResponse:
    if payload.decision != "APPROVE" and not (payload.reason or "").strip():
        return error_response(
            status_code=422,
            business_code=settings.constants.contract_reason_error,
            message="Từ chối hoặc yêu cầu bổ sung cần reason không rỗng.",
            settings=settings,
        )
    key_error = _validate_idempotency_key(idempotency_key, settings)
    if key_error:
        return key_error
    operation = "admin.contract_decision"
    started = _command_start(
        db,
        principal.user_id,
        operation,
        idempotency_key or "",
        payload.model_dump(mode="json") | {"requestId": str(request_id)},
        settings,
    )
    if isinstance(started, JSONResponse):
        db.rollback()
        return started
    if started is not None:
        db.rollback()
        return _replayed_response(started, settings)
    try:
        record = query_one(
            db,
            "SELECT status FROM metalift.contract_creation_requests WHERE id = :id FOR UPDATE",
            {"id": request_id},
        )
        if record is None:
            db.rollback()
            return _resource_not_found(settings)
        if record["status"] != "PENDING":
            db.rollback()
            return error_response(
                status_code=409,
                business_code=settings.constants.contract_pending_error,
                message="Yêu cầu hợp đồng không còn chờ quyết định.",
                settings=settings,
            )
        status_map = {
            "APPROVE": ("APPROVED", settings.constants.contract_approved, True),
            "REJECT": ("REJECTED", settings.constants.contract_rejected, False),
            "REQUEST_CHANGES": (
                "NEEDS_INFO",
                settings.constants.contract_changes_requested,
                False,
            ),
        }
        status, code, signing_allowed = status_map[payload.decision]
        reason = payload.reason.strip() if payload.reason else None
        execute_query(
            db,
            """
            UPDATE metalift.contract_creation_requests
            SET status = :status, decision = :decision, reason = :reason,
                decided_by = :actor_id, decided_at = clock_timestamp()
            WHERE id = :request_id
            """,
            {
                "status": status,
                "decision": payload.decision,
                "reason": reason,
                "actor_id": principal.user_id,
                "request_id": request_id,
            },
        )
        _audit(
            db,
            actor_id=principal.user_id,
            action=f"CONTRACT_{payload.decision}",
            entity_type="CONTRACT_CREATION_REQUEST",
            entity_id=request_id,
            reason=reason,
        )
        detail = _contract_detail(db, request_id)
        result = {"request": detail, "signingAllowed": signing_allowed}
        _command_complete(
            db,
            principal.user_id,
            operation,
            idempotency_key or "",
            started,
            code,
            result,
            200,
        )
        db.commit()
        return success_response(business_code=code, data=result, settings=settings)
    except Exception:
        db.rollback()
        raise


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


# Tải assignment mới nhất theo project hoặc trả null nếu chưa có.
def _active_assignment(db: Session, project_id: UUID) -> dict[str, object] | None:
    row = query_one(
        db,
        """
        SELECT ta.id AS "assignmentId", ta.request_id AS "requestId",
            ta.project_id AS "projectId", ta.technician_id AS "technicianId",
            tech.display_name AS "technicianName", ta.assigned_by AS "assignedBy",
            ta.assigned_at AS "assignedAt", ta.status, ta.reason
        FROM metalift.technical_assignments ta
        JOIN metalift.user_accounts tech ON tech.id = ta.technician_id
        WHERE ta.project_id = :project_id AND ta.status = 'ACTIVE'
        ORDER BY ta.assigned_at DESC LIMIT 1
        """,
        {"project_id": project_id},
    )
    return _assignment_resource(row)


# Tải schedule sắp tới còn hiệu lực của project.
def _next_schedule(db: Session, project_id: UUID) -> dict[str, object] | None:
    return query_one(
        db,
        """
        SELECT id AS "scheduleId", site_id AS "siteId", project_id AS "projectId",
            technician_id AS "technicianId", scheduled_at AS "scheduledAt", purpose,
            status, replaces_schedule_id AS "replacesScheduleId"
        FROM metalift.visit_schedules
        WHERE project_id = :project_id AND status = 'SCHEDULED'
            AND scheduled_at >= clock_timestamp()
        ORDER BY scheduled_at, id LIMIT 1
        """,
        {"project_id": project_id},
    )


# Trả hàng đợi dự án cùng Sale, phân công hiện tại và lịch kế tiếp.
@router.get("/projects", response_model=ApiResponse)
def list_projects(
    request: Request,
    principal: Annotated[AuthenticatedPrincipal, Depends(get_global_admin)],
    db: Annotated[Session, Depends(get_db)],
    q: str | None = None,
    stage: Literal[
        "HANDOVER", "INITIAL_SURVEY", "CONSTRUCTION_TO_OH", "INSTALLATION", "COMPLETED"
    ] | None = None,
    sale_id: Annotated[UUID | None, Query(alias="saleId")] = None,
    technician_id: Annotated[UUID | None, Query(alias="technicianId")] = None,
    page: Annotated[int, Query(ge=1)] = 1,
    page_size: Annotated[int, Query(alias="pageSize", ge=1, le=100)] = 20,
) -> ApiResponse:
    settings: Settings = request.app.state.settings
    params: dict[str, object] = {
        "q": f"%{q.strip()}%" if q and q.strip() else None,
        "stage": stage,
        "sale_id": sale_id,
        "technician_id": technician_id,
    }
    where = """(CAST(:q AS TEXT) IS NULL OR p.owner_full_name ILIKE :q OR p.owner_address ILIKE :q
            OR sale.display_name ILIKE :q)
        AND (CAST(:stage AS TEXT) IS NULL OR p.stage = :stage)
        AND (CAST(:sale_id AS UUID) IS NULL OR p.sale_id = :sale_id)
        AND (CAST(:technician_id AS UUID) IS NULL OR active.technician_id = :technician_id)"""
    source = f"""
        FROM metalift.projects p
        JOIN metalift.user_accounts sale ON sale.id = p.sale_id
        LEFT JOIN LATERAL (
            SELECT ta.technician_id FROM metalift.technical_assignments ta
            WHERE ta.project_id = p.id AND ta.status = 'ACTIVE' LIMIT 1
        ) active ON TRUE
        WHERE {where}
    """
    rows_sql = f"""
        SELECT p.id AS "projectId", p.created_at AS "createdAt", p.stage,
            jsonb_build_object('saleId', p.sale_id, 'displayName', sale.display_name) AS sale,
            (SELECT jsonb_build_object('assignmentId', ta.id, 'requestId', ta.request_id,
                'projectId', ta.project_id,
                'technician', jsonb_build_object('technicianId', ta.technician_id,
                    'displayName', technician.display_name),
                'assignedBy', ta.assigned_by, 'assignedAt', ta.assigned_at,
                'status', ta.status, 'reason', ta.reason)
             FROM metalift.technical_assignments ta
             JOIN metalift.user_accounts technician ON technician.id = ta.technician_id
             WHERE ta.project_id = p.id AND ta.status = 'ACTIVE' LIMIT 1) AS "activeAssignment",
            (SELECT jsonb_build_object('scheduleId', vs.id, 'siteId', vs.site_id,
                'projectId', vs.project_id, 'technicianId', vs.technician_id,
                'scheduledAt', vs.scheduled_at, 'purpose', vs.purpose, 'status', vs.status,
                'replacesScheduleId', vs.replaces_schedule_id)
             FROM metalift.visit_schedules vs
             WHERE vs.project_id = p.id AND vs.status = 'SCHEDULED'
                AND vs.scheduled_at >= clock_timestamp()
             ORDER BY vs.scheduled_at LIMIT 1) AS "nextVisitSchedule"
        {source}
        ORDER BY p.created_at DESC, p.id LIMIT :limit OFFSET :offset
    """
    return _list_response(
        db,
        rows_sql=rows_sql,
        count_sql=f"SELECT count(*) AS total {source}",
        params=params,
        page=page,
        page_size=page_size,
        settings=settings,
    )


# Trả thông tin project, sites, project requests và toàn bộ lịch sử assignment.
@router.get("/projects/{projectId}", response_model=ApiResponse)
def get_project_detail(
    project_id: Annotated[UUID, Path(alias="projectId")],
    request: Request,
    principal: Annotated[AuthenticatedPrincipal, Depends(get_global_admin)],
    db: Annotated[Session, Depends(get_db)],
) -> ApiResponse | JSONResponse:
    settings: Settings = request.app.state.settings
    project = query_one(
        db,
        """
        SELECT p.id AS "projectId", p.created_at AS "createdAt", p.stage,
            jsonb_build_object('saleId', p.sale_id, 'displayName', sale.display_name) AS sale,
            CASE WHEN p.owner_full_name IS NULL THEN NULL ELSE jsonb_build_object(
                'fullName', p.owner_full_name, 'phone', p.owner_phone,
                'address', p.owner_address, 'age', p.owner_age,
                'nationalId', p.owner_national_id, 'serviceName', p.owner_service_name,
                'notes', p.owner_notes) END AS "ownerDetails"
        FROM metalift.projects p JOIN metalift.user_accounts sale ON sale.id = p.sale_id
        WHERE p.id = :project_id
        """,
        {"project_id": project_id},
    )
    if project is None:
        return _resource_not_found(settings)
    project["activeAssignment"] = _active_assignment(db, project_id)
    project["nextVisitSchedule"] = _next_schedule(db, project_id)
    project["sites"] = query_many(
        db,
        """
        SELECT id AS "siteId", address, latitude, longitude
        FROM metalift.sites WHERE project_id = :project_id ORDER BY created_at, id
        """,
        {"project_id": project_id},
    )
    project["projectRequests"] = query_many(
        db,
        """
        SELECT pr.id AS "requestId", pr.project_id AS "projectId",
            jsonb_build_object('saleId', pr.sale_id, 'displayName', sale.display_name) AS sale,
            coalesce(pr.owner_details->>'fullName', p.owner_full_name, '') AS "ownerName",
            coalesce(pr.owner_details->>'address', p.owner_address, '') AS address,
            pr.status, pr.submitted_at AS "submittedAt"
        FROM metalift.project_requests pr
        JOIN metalift.user_accounts sale ON sale.id = pr.sale_id
        JOIN metalift.projects p ON p.id = pr.project_id
        WHERE pr.project_id = :project_id ORDER BY pr.submitted_at DESC
        """,
        {"project_id": project_id},
    )
    assignment_rows = query_many(
        db,
        """
        SELECT ta.id AS "assignmentId", ta.request_id AS "requestId",
            ta.project_id AS "projectId", ta.technician_id AS "technicianId",
            tech.display_name AS "technicianName", ta.assigned_by AS "assignedBy",
            ta.assigned_at AS "assignedAt", ta.status, ta.reason
        FROM metalift.technical_assignments ta
        JOIN metalift.user_accounts tech ON tech.id = ta.technician_id
        WHERE ta.project_id = :project_id ORDER BY ta.assigned_at DESC, ta.id DESC
        """,
        {"project_id": project_id},
    )
    project["assignmentHistory"] = [_assignment_resource(row) for row in assignment_rows]
    return success_response(data=project, settings=settings)


# Liệt kê project request theo trạng thái, Sale, từ khóa và thời gian.
@router.get("/project-requests", response_model=ApiResponse)
def list_project_requests(
    request: Request,
    principal: Annotated[AuthenticatedPrincipal, Depends(get_global_admin)],
    db: Annotated[Session, Depends(get_db)],
    status: Literal["SUBMITTED", "ASSIGNED"] = "SUBMITTED",
    sale_id: Annotated[UUID | None, Query(alias="saleId")] = None,
    q: str | None = None,
    from_at: Annotated[OffsetDateTime | None, Query(alias="from")] = None,
    to_at: Annotated[OffsetDateTime | None, Query(alias="to")] = None,
    page: Annotated[int, Query(ge=1)] = 1,
    page_size: Annotated[int, Query(alias="pageSize", ge=1, le=100)] = 20,
) -> ApiResponse:
    settings: Settings = request.app.state.settings
    params: dict[str, object] = {
        "status": status,
        "sale_id": sale_id,
        "q": f"%{q.strip()}%" if q and q.strip() else None,
        "from_at": from_at,
        "to_at": to_at,
    }
    where = """pr.status = :status AND (CAST(:sale_id AS UUID) IS NULL OR pr.sale_id = :sale_id)
        AND (CAST(:q AS TEXT) IS NULL OR pr.owner_details->>'fullName' ILIKE :q
            OR pr.owner_details->>'address' ILIKE :q OR sale.display_name ILIKE :q)
        AND (CAST(:from_at AS TIMESTAMPTZ) IS NULL OR pr.submitted_at >= :from_at)
        AND (CAST(:to_at AS TIMESTAMPTZ) IS NULL OR pr.submitted_at <= :to_at)"""
    source = f"""FROM metalift.project_requests pr
        JOIN metalift.user_accounts sale ON sale.id = pr.sale_id
        WHERE {where}"""
    rows_sql = f"""
        SELECT pr.id AS "requestId", pr.project_id AS "projectId",
            jsonb_build_object('saleId', pr.sale_id, 'displayName', sale.display_name) AS sale,
            coalesce(pr.owner_details->>'fullName', '') AS "ownerName",
            coalesce(pr.owner_details->>'address', '') AS address,
            pr.status, pr.submitted_at AS "submittedAt"
        {source} ORDER BY pr.submitted_at DESC, pr.id LIMIT :limit OFFSET :offset
    """
    return _list_response(
        db,
        rows_sql=rows_sql,
        count_sql=f"SELECT count(*) AS total {source}",
        params=params,
        page=page,
        page_size=page_size,
        settings=settings,
    )


# Đọc hồ sơ bàn giao chi tiết và assignment hiện tại.
@router.get("/project-requests/{requestId}", response_model=ApiResponse)
def get_project_request(
    request_id: Annotated[UUID, Path(alias="requestId")],
    request: Request,
    principal: Annotated[AuthenticatedPrincipal, Depends(get_global_admin)],
    db: Annotated[Session, Depends(get_db)],
) -> ApiResponse | JSONResponse:
    settings: Settings = request.app.state.settings
    row = query_one(
        db,
        """
        SELECT pr.id AS "requestId", pr.project_id AS "projectId",
            jsonb_build_object('saleId', pr.sale_id, 'displayName', sale.display_name) AS sale,
            coalesce(pr.owner_details->>'fullName', '') AS "ownerName",
            coalesce(pr.owner_details->>'address', '') AS address,
            pr.status, pr.submitted_at AS "submittedAt",
            pr.owner_details AS "ownerDetails"
        FROM metalift.project_requests pr
        JOIN metalift.user_accounts sale ON sale.id = pr.sale_id
        WHERE pr.id = :request_id
        """,
        {"request_id": request_id},
    )
    if row is None:
        return _resource_not_found(settings)
    assignment = query_one(
        db,
        """
        SELECT ta.id AS "assignmentId", ta.request_id AS "requestId",
            ta.project_id AS "projectId", ta.technician_id AS "technicianId",
            tech.display_name AS "technicianName", ta.assigned_by AS "assignedBy",
            ta.assigned_at AS "assignedAt", ta.status, ta.reason
        FROM metalift.technical_assignments ta
        JOIN metalift.user_accounts tech ON tech.id = ta.technician_id
        WHERE ta.request_id = :request_id AND ta.status = 'ACTIVE'
        ORDER BY ta.assigned_at DESC LIMIT 1
        """,
        {"request_id": request_id},
    )
    row["assignment"] = _assignment_resource(assignment)
    return success_response(data=row, settings=settings)


# Liệt kê tài khoản Technician đang hoạt động để Admin lựa chọn.
@router.get("/technicians", response_model=ApiResponse)
def list_technicians(
    request: Request,
    principal: Annotated[AuthenticatedPrincipal, Depends(get_global_admin)],
    db: Annotated[Session, Depends(get_db)],
    q: str | None = None,
    page: Annotated[int, Query(ge=1)] = 1,
    page_size: Annotated[int, Query(alias="pageSize", ge=1, le=100)] = 20,
) -> ApiResponse:
    settings: Settings = request.app.state.settings
    params: dict[str, object] = {"q": f"%{q.strip()}%" if q and q.strip() else None}
    where = """role = 'TECHNICIAN' AND is_active = TRUE
        AND (CAST(:q AS TEXT) IS NULL OR display_name ILIKE :q OR username ILIKE :q)"""
    return _list_response(
        db,
        rows_sql=f"""SELECT id AS "technicianId", display_name AS "displayName"
            FROM metalift.user_accounts WHERE {where}
            ORDER BY display_name, id LIMIT :limit OFFSET :offset""",
        count_sql=f"SELECT count(*) AS total FROM metalift.user_accounts WHERE {where}",
        params=params,
        page=page,
        page_size=page_size,
        settings=settings,
    )


# Gán Technician lần đầu hoặc thay người đang phụ trách và lưu lịch sử.
@router.post(
    "/project-requests/{requestId}/assignments",
    response_model=ApiResponse,
    status_code=201,
)
def assign_project_request(
    request_id: Annotated[UUID, Path(alias="requestId")],
    payload: AssignmentCommand,
    request: Request,
    principal: Annotated[AuthenticatedPrincipal, Depends(get_global_admin)],
    db: Annotated[Session, Depends(get_db)],
    idempotency_key: Annotated[str | None, Header(alias="Idempotency-Key")] = None,
) -> ApiResponse | JSONResponse:
    settings: Settings = request.app.state.settings
    return _assign_project_command(request_id, payload, db, principal, idempotency_key, settings)


# Phân công kỹ thuật atomically và phân biệt lần đầu với thay đổi.
def _assign_project_command(
    request_id: UUID,
    payload: AssignmentCommand,
    db: Session,
    principal: AuthenticatedPrincipal,
    idempotency_key: str | None,
    settings: Settings,
) -> ApiResponse | JSONResponse:
    key_error = _validate_idempotency_key(idempotency_key, settings)
    if key_error:
        return key_error
    operation = "admin.project_assignment"
    started = _command_start(
        db,
        principal.user_id,
        operation,
        idempotency_key or "",
        payload.model_dump(mode="json") | {"requestId": str(request_id)},
        settings,
    )
    if isinstance(started, JSONResponse):
        db.rollback()
        return started
    if started is not None:
        db.rollback()
        return _replayed_response(started, settings)
    try:
        project_request = query_one(
            db,
            """
            SELECT id, project_id, status FROM metalift.project_requests
            WHERE id = :request_id FOR UPDATE
            """,
            {"request_id": request_id},
        )
        if project_request is None:
            db.rollback()
            return _resource_not_found(settings)
        if project_request["status"] not in {"SUBMITTED", "ASSIGNED"}:
            db.rollback()
            return error_response(
                status_code=409,
                business_code=settings.constants.assignment_invalid_request,
                message="Yêu cầu bàn giao chưa ở trạng thái có thể phân công.",
                settings=settings,
            )
        technician = query_one(
            db,
            """
            SELECT id, role, is_active, display_name FROM metalift.user_accounts
            WHERE id = :id FOR SHARE
            """,
            {"id": payload.technicianId},
        )
        if technician is None:
            db.rollback()
            return error_response(
                status_code=404,
                business_code=settings.constants.assignment_not_found,
                message="Không tìm thấy tài khoản Kỹ thuật.",
                settings=settings,
            )
        if technician["role"] != "TECHNICIAN" or not technician["is_active"]:
            db.rollback()
            return error_response(
                status_code=422,
                business_code=settings.constants.assignment_wrong_role,
                message="Tài khoản được chọn không phải Kỹ thuật đang hoạt động.",
                settings=settings,
            )
        current = query_one(
            db,
            """
            SELECT id, technician_id FROM metalift.technical_assignments
            WHERE project_id = :project_id AND status = 'ACTIVE' FOR UPDATE
            """,
            {"project_id": project_request["project_id"]},
        )
        reason = payload.reason.strip() if payload.reason else None
        if current is not None and not reason:
            db.rollback()
            return error_response(
                status_code=422,
                business_code=settings.constants.required_field_missing,
                message="Cần reason khi thay Technician hiện tại.",
                settings=settings,
            )
        if current is not None and current["technician_id"] == payload.technicianId:
            db.rollback()
            return _resource_conflict(settings)
        if current is not None:
            execute_query(
                db,
                "UPDATE metalift.technical_assignments SET status = 'REPLACED' WHERE id = :id",
                {"id": current["id"]},
            )
        inserted = query_one(
            db,
            """
            INSERT INTO metalift.technical_assignments
                (request_id, project_id, technician_id, assigned_by, status, reason)
            VALUES (:request_id, :project_id, :technician_id, :assigned_by, 'ACTIVE', :reason)
            RETURNING id AS "assignmentId", request_id AS "requestId",
                project_id AS "projectId", technician_id AS "technicianId",
                assigned_by AS "assignedBy", assigned_at AS "assignedAt", status, reason
            """,
            {
                "request_id": request_id,
                "project_id": project_request["project_id"],
                "technician_id": payload.technicianId,
                "assigned_by": principal.user_id,
                "reason": reason,
            },
        )
        if inserted is None:
            raise RuntimeError("Không tạo được phân công kỹ thuật.")
        inserted["technicianName"] = technician["display_name"]
        execute_query(
            db,
            "UPDATE metalift.project_requests SET status = 'ASSIGNED' WHERE id = :id",
            {"id": request_id},
        )
        _audit(
            db,
            actor_id=principal.user_id,
            action="TECHNICIAN_ASSIGNED" if current is None else "TECHNICIAN_REPLACED",
            entity_type="TECHNICAL_ASSIGNMENT",
            entity_id=inserted["assignmentId"],
            reason=reason,
        )
        active_resource = _assignment_resource(inserted)
        previous_resource = None
        if current is not None:
            old_row = query_one(
                db,
                """
                SELECT ta.id AS "assignmentId", ta.request_id AS "requestId",
                    ta.project_id AS "projectId", ta.technician_id AS "technicianId",
                    tech.display_name AS "technicianName", ta.assigned_by AS "assignedBy",
                    ta.assigned_at AS "assignedAt", ta.status, ta.reason
                FROM metalift.technical_assignments ta
                JOIN metalift.user_accounts tech ON tech.id = ta.technician_id
                WHERE ta.id = :id
                """,
                {"id": current["id"]},
            )
            previous_resource = _assignment_resource(old_row)
        result = {"activeAssignment": active_resource, "previousAssignment": previous_resource}
        code = (
            settings.constants.assignment_created
            if current is None
            else settings.constants.assignment_replaced
        )
        _command_complete(
            db,
            principal.user_id,
            operation,
            idempotency_key or "",
            started,
            code,
            result,
            201,
        )
        db.commit()
        return success_response(business_code=code, data=result, settings=settings)
    except IntegrityError:
        db.rollback()
        return _resource_conflict(settings)
    except Exception:
        db.rollback()
        raise


# Tải schedule cùng các thuộc tính contract dùng ở response Admin.
def _schedule_resource(db: Session, schedule_id: UUID) -> dict[str, object] | None:
    return query_one(
        db,
        """
        SELECT id AS "scheduleId", site_id AS "siteId", project_id AS "projectId",
            technician_id AS "technicianId", scheduled_at AS "scheduledAt", purpose,
            status, replaces_schedule_id AS "replacesScheduleId"
        FROM metalift.visit_schedules WHERE id = :schedule_id
        """,
        {"schedule_id": schedule_id},
    )


# Tải summary schedule change kèm thông tin requester.
def _schedule_change_summary(db: Session, request_id: UUID) -> dict[str, object] | None:
    return query_one(
        db,
        """
        SELECT r.id AS "requestId", r.schedule_id AS "scheduleId",
            r.project_id AS "projectId", r.requested_action AS "requestedAction",
            r.status, r.requested_at AS "requestedAt",
            jsonb_build_object('userId', r.requester_id, 'displayName', a.display_name,
                'role', r.requester_role) AS requester
        FROM metalift.schedule_change_requests r
        JOIN metalift.user_accounts a ON a.id = r.requester_id
        WHERE r.id = :request_id
        """,
        {"request_id": request_id},
    )


# Liệt kê yêu cầu đổi/hủy lịch theo project, kỹ thuật, trạng thái và thời gian.
@router.get("/visit-schedule-change-requests", response_model=ApiResponse)
def list_schedule_change_requests(
    request: Request,
    principal: Annotated[AuthenticatedPrincipal, Depends(get_global_admin)],
    db: Annotated[Session, Depends(get_db)],
    status: Literal["PENDING", "APPROVED", "REJECTED"] = "PENDING",
    project_id: Annotated[UUID | None, Query(alias="projectId")] = None,
    technician_id: Annotated[UUID | None, Query(alias="technicianId")] = None,
    from_at: Annotated[OffsetDateTime | None, Query(alias="from")] = None,
    to_at: Annotated[OffsetDateTime | None, Query(alias="to")] = None,
    page: Annotated[int, Query(ge=1)] = 1,
    page_size: Annotated[int, Query(alias="pageSize", ge=1, le=100)] = 20,
) -> ApiResponse:
    settings: Settings = request.app.state.settings
    params: dict[str, object] = {
        "status": status,
        "project_id": project_id,
        "technician_id": technician_id,
        "from_at": from_at,
        "to_at": to_at,
    }
    where = """r.status = :status
        AND (CAST(:project_id AS UUID) IS NULL OR r.project_id = :project_id)
        AND (CAST(:technician_id AS UUID) IS NULL OR s.technician_id = :technician_id)
        AND (CAST(:from_at AS TIMESTAMPTZ) IS NULL OR r.requested_at >= :from_at)
        AND (CAST(:to_at AS TIMESTAMPTZ) IS NULL OR r.requested_at <= :to_at)"""
    source = f"""FROM metalift.schedule_change_requests r
        JOIN metalift.visit_schedules s ON s.id = r.schedule_id
        JOIN metalift.user_accounts a ON a.id = r.requester_id WHERE {where}"""
    rows_sql = f"""
        SELECT r.id AS "requestId", r.schedule_id AS "scheduleId",
            r.project_id AS "projectId", r.requested_action AS "requestedAction",
            r.status, r.requested_at AS "requestedAt",
            jsonb_build_object('userId', r.requester_id, 'displayName', a.display_name,
                'role', r.requester_role) AS requester
        {source}
        ORDER BY r.requested_at DESC, r.id LIMIT :limit OFFSET :offset
    """
    return _list_response(
        db,
        rows_sql=rows_sql,
        count_sql=f"SELECT count(*) AS total {source}",
        params=params,
        page=page,
        page_size=page_size,
        settings=settings,
    )


# Đọc yêu cầu đổi/hủy cùng lý do và lịch gốc.
@router.get("/visit-schedule-change-requests/{requestId}", response_model=ApiResponse)
def get_schedule_change_request(
    request_id: Annotated[UUID, Path(alias="requestId")],
    request: Request,
    principal: Annotated[AuthenticatedPrincipal, Depends(get_global_admin)],
    db: Annotated[Session, Depends(get_db)],
) -> ApiResponse | JSONResponse:
    settings: Settings = request.app.state.settings
    summary = _schedule_change_summary(db, request_id)
    if summary is None:
        return _resource_not_found(settings)
    row = query_one(
        db,
        """
        SELECT reason, requested_datetime AS "requestedDateTime"
        FROM metalift.schedule_change_requests WHERE id = :id
        """,
        {"id": request_id},
    )
    summary.update(row or {})
    summary["originalSchedule"] = _schedule_resource(
        db,
        UUID(str(summary["scheduleId"])),
    )
    return success_response(data=summary, settings=settings)


# Xử lý duyệt hoặc từ chối request lịch, thay schedule và cập nhật outbox.
@router.post(
    "/visit-schedule-change-requests/{requestId}/decision",
    response_model=ApiResponse,
)
def decide_schedule_change(
    request_id: Annotated[UUID, Path(alias="requestId")],
    payload: ScheduleDecisionRequest,
    request: Request,
    principal: Annotated[AuthenticatedPrincipal, Depends(get_global_admin)],
    db: Annotated[Session, Depends(get_db)],
    idempotency_key: Annotated[str | None, Header(alias="Idempotency-Key")] = None,
) -> ApiResponse | JSONResponse:
    settings: Settings = request.app.state.settings
    return _decide_schedule_command(request_id, payload, db, principal, idempotency_key, settings)


# Ghi quyết định lịch cùng lịch thay thế, reminder outbox, audit và replay.
def _decide_schedule_command(
    request_id: UUID,
    payload: ScheduleDecisionRequest,
    db: Session,
    principal: AuthenticatedPrincipal,
    idempotency_key: str | None,
    settings: Settings,
) -> ApiResponse | JSONResponse:
    key_error = _validate_idempotency_key(idempotency_key, settings)
    if key_error:
        return key_error
    operation = "admin.schedule_change_decision"
    started = _command_start(
        db,
        principal.user_id,
        operation,
        idempotency_key or "",
        payload.model_dump(mode="json") | {"requestId": str(request_id)},
        settings,
    )
    if isinstance(started, JSONResponse):
        db.rollback()
        return started
    if started is not None:
        db.rollback()
        return _replayed_response(started, settings)
    try:
        change = query_one(
            db,
            "SELECT * FROM metalift.schedule_change_requests WHERE id = :id FOR UPDATE",
            {"id": request_id},
        )
        if change is None:
            db.rollback()
            return _resource_not_found(settings)
        if change["status"] != "PENDING":
            db.rollback()
            return error_response(
                status_code=409,
                business_code=settings.constants.schedule_pending_error,
                message="Yêu cầu đổi/hủy lịch không còn chờ quyết định.",
                settings=settings,
            )
        original = query_one(
            db,
            "SELECT * FROM metalift.visit_schedules WHERE id = :id FOR UPDATE",
            {"id": change["schedule_id"]},
        )
        if original is None:
            db.rollback()
            return _resource_not_found(settings)
        if (
            payload.decision == "APPROVE"
            and change["requested_action"] == "CANCEL"
            and payload.replacementSchedule is not None
        ):
            db.rollback()
            return error_response(
                status_code=422,
                business_code=settings.constants.invalid_field,
                message="Yêu cầu CANCEL không nhận replacementSchedule.",
                settings=settings,
            )
        replacement = None
        reminder_series = None
        reason = payload.reason.strip() if payload.reason else None
        if payload.decision == "APPROVE" and change["requested_action"] == "RESCHEDULE":
            if payload.replacementSchedule is None:
                db.rollback()
                return error_response(
                    status_code=422,
                    business_code=settings.constants.schedule_replacement_required,
                    message="Duyệt đổi lịch cần replacementSchedule.",
                    settings=settings,
                )
            new_time = payload.replacementSchedule.scheduledAt
            new_purpose = payload.replacementSchedule.purpose
            if new_time is None or new_purpose is None:
                db.rollback()
                return error_response(
                    status_code=422,
                    business_code=settings.constants.schedule_replacement_required,
                    message="Lịch thay thế cần scheduledAt và purpose.",
                    settings=settings,
                )
            if (
                new_time.tzinfo is None
                or new_time.utcoffset() is None
                or new_time <= datetime.now(UTC)
            ):
                db.rollback()
                return error_response(
                    status_code=422,
                    business_code=settings.constants.schedule_invalid_datetime,
                    message="Lịch thay thế phải nằm trong tương lai.",
                    settings=settings,
                )
            updated = query_one(
                db,
                """
                UPDATE metalift.visit_schedules SET status = 'SUPERSEDED'
                WHERE id = :id AND status = 'SCHEDULED'
                RETURNING id
                """,
                {"id": original["id"]},
            )
            if updated is None:
                db.rollback()
                return _resource_state_conflict(settings)
            execute_query(
                db,
                """
                UPDATE metalift.reminder_series SET status = 'SUPERSEDED'
                WHERE schedule_id = :schedule_id AND status = 'ACTIVE'
                """,
                {"schedule_id": original["id"]},
            )
            execute_query(
                db,
                """
                UPDATE metalift.reminder_outbox SET status = 'SUPERSEDED'
                WHERE series_id IN (SELECT id FROM metalift.reminder_series
                    WHERE schedule_id = :schedule_id)
                """,
                {"schedule_id": original["id"]},
            )
            replacement = query_one(
                db,
                """
                INSERT INTO metalift.visit_schedules
                    (site_id, project_id, technician_id, scheduled_at, purpose,
                        status, replaces_schedule_id)
                VALUES (:site_id, :project_id, :technician_id, :scheduled_at,
                    :purpose, 'SCHEDULED', :original_id)
                RETURNING id AS "scheduleId", site_id AS "siteId", project_id AS "projectId",
                    technician_id AS "technicianId", scheduled_at AS "scheduledAt", purpose,
                    status, replaces_schedule_id AS "replacesScheduleId"
                """,
                {
                    "site_id": original["site_id"],
                    "project_id": original["project_id"],
                    "technician_id": original["technician_id"],
                    "scheduled_at": new_time,
                    "purpose": new_purpose,
                    "original_id": original["id"],
                },
            )
            if replacement is None:
                raise RuntimeError("Không tạo được lịch thay thế.")
            if new_purpose in {"PIT", "CONSTRUCTION_CHECK"}:
                series = query_one(
                    db,
                    """
                    INSERT INTO metalift.reminder_series (schedule_id)
                    VALUES (:schedule_id) RETURNING id
                    """,
                    {"schedule_id": replacement["scheduleId"]},
                )
                if series is None:
                    raise RuntimeError("Không tạo được reminder series.")
                reminder_series = {"status": "ACTIVE", "dayCount": 3}
                local_date = new_time.astimezone(ZoneInfo("Asia/Ho_Chi_Minh")).date()
                today = datetime.now(ZoneInfo("Asia/Ho_Chi_Minh")).date()
                for days_before in (3, 2, 1):
                    reminder_date = local_date - timedelta(days=days_before)
                    if reminder_date >= today:
                        execute_query(
                            db,
                            """
                            INSERT INTO metalift.reminder_outbox
                                (series_id, recipient_user_id, scheduled_date)
                            VALUES (:series_id, :recipient_id, :scheduled_date)
                            ON CONFLICT (series_id, recipient_user_id, scheduled_date) DO NOTHING
                            """,
                            {
                                "series_id": series["id"],
                                "recipient_id": original["technician_id"],
                                "scheduled_date": reminder_date,
                            },
                        )
        elif payload.decision == "APPROVE" and change["requested_action"] == "CANCEL":
            updated = query_one(
                db,
                """
                UPDATE metalift.visit_schedules SET status = 'CANCELLED'
                WHERE id = :id AND status = 'SCHEDULED' RETURNING id
                """,
                {"id": original["id"]},
            )
            if updated is None:
                db.rollback()
                return _resource_state_conflict(settings)
            execute_query(
                db,
                """
                UPDATE metalift.reminder_series SET status = 'SUPERSEDED'
                WHERE schedule_id = :schedule_id AND status = 'ACTIVE'
                """,
                {"schedule_id": original["id"]},
            )
            execute_query(
                db,
                """
                UPDATE metalift.reminder_outbox SET status = 'SUPERSEDED'
                WHERE series_id IN (SELECT id FROM metalift.reminder_series
                    WHERE schedule_id = :schedule_id)
                """,
                {"schedule_id": original["id"]},
            )
        new_status = "APPROVED" if payload.decision == "APPROVE" else "REJECTED"
        execute_query(
            db,
            """
            UPDATE metalift.schedule_change_requests SET status = :status,
                decision_reason = :reason, decided_by = :actor_id,
                decided_at = clock_timestamp()
            WHERE id = :id
            """,
            {
                "status": new_status,
                "reason": reason,
                "actor_id": principal.user_id,
                "id": request_id,
            },
        )
        _audit(
            db,
            actor_id=principal.user_id,
            action=f"SCHEDULE_CHANGE_{payload.decision}_{change['requested_action']}",
            entity_type="SCHEDULE_CHANGE_REQUEST",
            entity_id=request_id,
            reason=reason,
        )
        request_summary = _schedule_change_summary(db, request_id)
        original_resource = _schedule_resource(db, original["id"])
        code = (
            settings.constants.schedule_rejected
            if payload.decision == "REJECT"
            else settings.constants.schedule_rescheduled
            if change["requested_action"] == "RESCHEDULE"
            else settings.constants.schedule_cancelled
        )
        result = {
            "request": request_summary,
            "originalSchedule": original_resource,
            "replacementSchedule": replacement,
            "reminderSeries": reminder_series,
        }
        _command_complete(
            db,
            principal.user_id,
            operation,
            idempotency_key or "",
            started,
            code,
            result,
            200,
        )
        db.commit()
        return success_response(business_code=code, data=result, settings=settings)
    except Exception:
        db.rollback()
        raise


# Liệt kê SiteVisit có GPS lệch quá ngưỡng hoặc không có tọa độ.
@router.get("/site-visit-location-reviews", response_model=ApiResponse)
def list_location_reviews(
    request: Request,
    principal: Annotated[AuthenticatedPrincipal, Depends(get_global_admin)],
    db: Annotated[Session, Depends(get_db)],
    status: Literal["PENDING", "APPROVED", "REJECTED", "OVERRIDDEN"] = "PENDING",
    project_id: Annotated[UUID | None, Query(alias="projectId")] = None,
    technician_id: Annotated[UUID | None, Query(alias="technicianId")] = None,
    from_at: Annotated[OffsetDateTime | None, Query(alias="from")] = None,
    to_at: Annotated[OffsetDateTime | None, Query(alias="to")] = None,
    page: Annotated[int, Query(ge=1)] = 1,
    page_size: Annotated[int, Query(alias="pageSize", ge=1, le=100)] = 20,
) -> ApiResponse:
    settings: Settings = request.app.state.settings
    params: dict[str, object] = {
        "status": status,
        "project_id": project_id,
        "technician_id": technician_id,
        "from_at": from_at,
        "to_at": to_at,
    }
    where = """v.review_status = :status
        AND (v.gps_status = 'MISSING' OR v.distance_meters > 50)
        AND (CAST(:project_id AS UUID) IS NULL OR v.project_id = :project_id)
        AND (CAST(:technician_id AS UUID) IS NULL OR v.technician_id = :technician_id)
        AND (CAST(:from_at AS TIMESTAMPTZ) IS NULL OR v.visited_at >= :from_at)
        AND (CAST(:to_at AS TIMESTAMPTZ) IS NULL OR v.visited_at <= :to_at)"""
    source = f"""FROM metalift.site_visits v
        JOIN metalift.user_accounts tech ON tech.id = v.technician_id WHERE {where}"""
    rows_sql = f"""
        SELECT v.id AS "siteVisitId", v.project_id AS "projectId", v.site_id AS "siteId",
            jsonb_build_object('technicianId', v.technician_id, 'displayName', tech.display_name)
                AS technician,
            v.gps_status AS "gpsStatus", v.distance_meters AS "distanceMeters",
            v.review_status AS "reviewStatus", v.visited_at AS "visitedAt"
        {source}
        ORDER BY v.visited_at DESC, v.id LIMIT :limit OFFSET :offset
    """
    return _list_response(
        db,
        rows_sql=rows_sql,
        count_sql=f"SELECT count(*) AS total {source}",
        params=params,
        page=page,
        page_size=page_size,
        settings=settings,
    )


# Đọc dữ liệu lịch, site, GPS và xác nhận Technician của một SiteVisit.
@router.get("/site-visit-location-reviews/{siteVisitId}", response_model=ApiResponse)
def get_location_review(
    site_visit_id: Annotated[UUID, Path(alias="siteVisitId")],
    request: Request,
    principal: Annotated[AuthenticatedPrincipal, Depends(get_global_admin)],
    db: Annotated[Session, Depends(get_db)],
) -> ApiResponse | JSONResponse:
    settings: Settings = request.app.state.settings
    row = query_one(
        db,
        """
        SELECT v.id AS "siteVisitId", v.project_id AS "projectId", v.site_id AS "siteId",
            jsonb_build_object('technicianId', v.technician_id, 'displayName', tech.display_name)
                AS technician,
            v.gps_status AS "gpsStatus", v.distance_meters AS "distanceMeters",
            v.review_status AS "reviewStatus", v.visited_at AS "visitedAt",
            jsonb_build_object('scheduleId', s.id, 'siteId', s.site_id,
                'projectId', s.project_id, 'technicianId', s.technician_id,
                'scheduledAt', s.scheduled_at, 'purpose', s.purpose, 'status', s.status,
                'replacesScheduleId', s.replaces_schedule_id) AS schedule,
            jsonb_build_object('siteId', site.id, 'address', site.address,
                'latitude', site.latitude, 'longitude', site.longitude) AS site,
            v.technician_confirmed_at AS "technicianConfirmedAt"
        FROM metalift.site_visits v
        JOIN metalift.user_accounts tech ON tech.id = v.technician_id
        JOIN metalift.visit_schedules s ON s.id = v.schedule_id
        JOIN metalift.sites site ON site.id = v.site_id
        WHERE v.id = :id AND (v.gps_status = 'MISSING' OR v.distance_meters > 50)
        """,
        {"id": site_visit_id},
    )
    if row is None:
        return _resource_not_found(settings)
    row["locationChecks"] = query_many(
        db,
        """
        SELECT latitude, longitude, checked_at AS "checkedAt",
            distance_meters AS "distanceMeters"
        FROM metalift.location_checks WHERE site_visit_id = :id
        ORDER BY checked_at, id
        """,
        {"id": site_visit_id},
    )
    return success_response(data=row, settings=settings)


# Ghi quyết định vị trí sau khi khóa SiteVisit đang chờ xử lý.
@router.post(
    "/site-visit-location-reviews/{siteVisitId}/decision",
    response_model=ApiResponse,
)
def decide_location_review(
    site_visit_id: Annotated[UUID, Path(alias="siteVisitId")],
    payload: LocationDecisionRequest,
    request: Request,
    principal: Annotated[AuthenticatedPrincipal, Depends(get_global_admin)],
    db: Annotated[Session, Depends(get_db)],
    idempotency_key: Annotated[str | None, Header(alias="Idempotency-Key")] = None,
) -> ApiResponse | JSONResponse:
    settings: Settings = request.app.state.settings
    return _decide_location_command(
        site_visit_id, payload, db, principal, idempotency_key, settings
    )


# Cập nhật ngoại lệ GPS, yêu cầu xác nhận khi GPS thiếu và lưu audit.
def _decide_location_command(
    site_visit_id: UUID,
    payload: LocationDecisionRequest,
    db: Session,
    principal: AuthenticatedPrincipal,
    idempotency_key: str | None,
    settings: Settings,
) -> ApiResponse | JSONResponse:
    key_error = _validate_idempotency_key(idempotency_key, settings)
    if key_error:
        return key_error
    reason = payload.reason.strip() if payload.reason else None
    if payload.decision in {"REJECT", "OVERRIDE"} and not reason:
        return error_response(
            status_code=422,
            business_code=settings.constants.visit_reason_required,
            message="Từ chối hoặc ghi đè GPS cần reason.",
            settings=settings,
        )
    operation = "admin.location_review_decision"
    started = _command_start(
        db,
        principal.user_id,
        operation,
        idempotency_key or "",
        payload.model_dump(mode="json") | {"siteVisitId": str(site_visit_id)},
        settings,
    )
    if isinstance(started, JSONResponse):
        db.rollback()
        return started
    if started is not None:
        db.rollback()
        return _replayed_response(started, settings)
    try:
        visit = query_one(
            db,
            "SELECT * FROM metalift.site_visits WHERE id = :id FOR UPDATE",
            {"id": site_visit_id},
        )
        if visit is None or (
            visit["gps_status"] != "MISSING"
            and (visit["distance_meters"] is None or visit["distance_meters"] <= 50)
        ):
            db.rollback()
            return _resource_not_found(settings)
        if visit["review_status"] != "PENDING":
            db.rollback()
            return _resource_state_conflict(settings)
        if (
            payload.decision == "APPROVE"
            and visit["gps_status"] == "MISSING"
            and visit["technician_confirmed_at"] is None
        ):
            db.rollback()
            return error_response(
                status_code=409,
                business_code=settings.constants.visit_confirmation_required,
                message="Kỹ thuật cần xác nhận trước khi duyệt SiteVisit thiếu GPS.",
                settings=settings,
            )
        status = {
            "APPROVE": "APPROVED",
            "REJECT": "REJECTED",
            "OVERRIDE": "OVERRIDDEN",
        }[payload.decision]
        recognized = payload.decision in {"APPROVE", "OVERRIDE"}
        row = query_one(
            db,
            """
            UPDATE metalift.site_visits SET review_status = :status,
                visit_recognized = :recognized, decided_by = :actor_id,
                decided_at = clock_timestamp(), reason = :reason
            WHERE id = :id
            RETURNING id AS "siteVisitId", review_status AS "reviewStatus",
                visit_recognized AS "visitRecognized", decided_by AS "decidedBy",
                decided_at AS "decidedAt", reason
            """,
            {
                "status": status,
                "recognized": recognized,
                "actor_id": principal.user_id,
                "reason": reason,
                "id": site_visit_id,
            },
        )
        _audit(
            db,
            actor_id=principal.user_id,
            action=f"LOCATION_REVIEW_{payload.decision}",
            entity_type="SITE_VISIT",
            entity_id=site_visit_id,
            reason=reason,
        )
        code = {
            "APPROVE": settings.constants.visit_approved,
            "OVERRIDE": settings.constants.visit_overridden,
            "REJECT": settings.constants.visit_rejected,
        }[payload.decision]
        _command_complete(
            db,
            principal.user_id,
            operation,
            idempotency_key or "",
            started,
            code,
            row,
            200,
        )
        db.commit()
        return success_response(business_code=code, data=row, settings=settings)
    except Exception:
        db.rollback()
        raise


# Liệt kê feedback khách hàng theo rating, project, visit, technician và thời gian.
@router.get("/visit-feedback", response_model=ApiResponse)
def list_visit_feedback(
    request: Request,
    principal: Annotated[AuthenticatedPrincipal, Depends(get_global_admin)],
    db: Annotated[Session, Depends(get_db)],
    project_id: Annotated[UUID | None, Query(alias="projectId")] = None,
    site_visit_id: Annotated[UUID | None, Query(alias="siteVisitId")] = None,
    technician_id: Annotated[UUID | None, Query(alias="technicianId")] = None,
    rating: Annotated[int | None, Query(ge=1, le=5)] = None,
    from_at: Annotated[OffsetDateTime | None, Query(alias="from")] = None,
    to_at: Annotated[OffsetDateTime | None, Query(alias="to")] = None,
    page: Annotated[int, Query(ge=1)] = 1,
    page_size: Annotated[int, Query(alias="pageSize", ge=1, le=100)] = 20,
) -> ApiResponse:
    settings: Settings = request.app.state.settings
    params: dict[str, object] = {
        "project_id": project_id,
        "site_visit_id": site_visit_id,
        "technician_id": technician_id,
        "rating": rating,
        "from_at": from_at,
        "to_at": to_at,
    }
    where = """(CAST(:project_id AS UUID) IS NULL OR f.project_id = :project_id)
        AND (CAST(:site_visit_id AS UUID) IS NULL OR f.site_visit_id = :site_visit_id)
        AND (CAST(:technician_id AS UUID) IS NULL OR f.technician_id = :technician_id)
        AND (CAST(:rating AS SMALLINT) IS NULL OR f.rating = :rating)
        AND (CAST(:from_at AS TIMESTAMPTZ) IS NULL OR f.submitted_at >= :from_at)
        AND (CAST(:to_at AS TIMESTAMPTZ) IS NULL OR f.submitted_at <= :to_at)"""
    source = f"""FROM metalift.visit_feedback f
        JOIN metalift.user_accounts tech ON tech.id = f.technician_id WHERE {where}"""
    rows_sql = f"""
        SELECT f.id AS "feedbackId", f.site_visit_id AS "siteVisitId",
            f.project_id AS "projectId",
            jsonb_build_object('technicianId', f.technician_id, 'displayName', tech.display_name)
                AS technician,
            jsonb_build_object('customerId', f.customer_id, 'displayName',
                f.customer_display_name) AS customer,
            f.rating, f.comment, f.submitted_at AS "submittedAt"
        {source}
        ORDER BY f.submitted_at DESC, f.id LIMIT :limit OFFSET :offset
    """
    return _list_response(
        db,
        rows_sql=rows_sql,
        count_sql=f"SELECT count(*) AS total {source}",
        params=params,
        page=page,
        page_size=page_size,
        settings=settings,
    )


# Liệt kê thông báo của Admin hiện tại theo loại, trạng thái đọc và ngày.
@router.get("/notifications", response_model=ApiResponse)
def list_admin_notifications(
    request: Request,
    principal: Annotated[AuthenticatedPrincipal, Depends(get_global_admin)],
    db: Annotated[Session, Depends(get_db)],
    kind: Literal[
        "CONTRACT_REQUEST", "PROJECT_REQUEST", "SCHEDULE_CHANGE_REQUEST",
        "LOCATION_REVIEW", "AI_FINDING", "AI_INSTRUCTION_REQUEST"
    ] | None = None,
    is_read: Annotated[bool | None, Query(alias="isRead")] = None,
    from_at: Annotated[OffsetDateTime | None, Query(alias="from")] = None,
    to_at: Annotated[OffsetDateTime | None, Query(alias="to")] = None,
    page: Annotated[int, Query(ge=1)] = 1,
    page_size: Annotated[int, Query(alias="pageSize", ge=1, le=100)] = 20,
) -> ApiResponse:
    settings: Settings = request.app.state.settings
    params: dict[str, object] = {
        "admin_id": principal.user_id,
        "kind": kind,
        "is_read": is_read,
        "from_at": from_at,
        "to_at": to_at,
    }
    where = """recipient_admin_id = :admin_id
        AND (CAST(:kind AS TEXT) IS NULL OR kind = :kind)
        AND (CAST(:is_read AS BOOLEAN) IS NULL OR (read_at IS NOT NULL) = :is_read)
        AND (CAST(:from_at AS TIMESTAMPTZ) IS NULL OR created_at >= :from_at)
        AND (CAST(:to_at AS TIMESTAMPTZ) IS NULL OR created_at <= :to_at)"""
    return _list_response(
        db,
        rows_sql=f"""
            SELECT id AS "notificationId", kind, message, created_at AS "createdAt",
                sent_at AS "sentAt", read_at AS "readAt",
                related_entity_type AS "relatedEntityType",
                related_entity_id AS "relatedEntityId"
            FROM metalift.admin_notifications WHERE {where}
            ORDER BY created_at DESC, id LIMIT :limit OFFSET :offset
        """,
        count_sql=f"SELECT count(*) AS total FROM metalift.admin_notifications WHERE {where}",
        params=params,
        page=page,
        page_size=page_size,
        settings=settings,
    )


# Đánh dấu thông báo đã đọc an toàn khi lệnh được gửi lại.
@router.post(
    "/notifications/{notificationId}/read",
    response_model=ApiResponse,
)
def mark_notification_read(
    notification_id: Annotated[UUID, Path(alias="notificationId")],
    request: Request,
    principal: Annotated[AuthenticatedPrincipal, Depends(get_global_admin)],
    db: Annotated[Session, Depends(get_db)],
    idempotency_key: Annotated[str | None, Header(alias="Idempotency-Key")] = None,
) -> ApiResponse | JSONResponse:
    settings: Settings = request.app.state.settings
    key_error = _validate_idempotency_key(idempotency_key, settings)
    if key_error:
        return key_error
    operation = "admin.notification_read"
    started = _command_start(
        db,
        principal.user_id,
        operation,
        idempotency_key or "",
        {"notificationId": str(notification_id)},
        settings,
    )
    if isinstance(started, JSONResponse):
        db.rollback()
        return started
    if started is not None:
        db.rollback()
        return _replayed_response(started, settings)
    try:
        notification = query_one(
            db,
            """
            SELECT id FROM metalift.admin_notifications
            WHERE id = :id AND recipient_admin_id = :admin_id FOR UPDATE
            """,
            {"id": notification_id, "admin_id": principal.user_id},
        )
        if notification is None:
            db.rollback()
            return _resource_not_found(settings)
        updated = query_one(
            db,
            """
            UPDATE metalift.admin_notifications SET read_at = coalesce(read_at, clock_timestamp())
            WHERE id = :id RETURNING id AS "notificationId", kind, message,
                created_at AS "createdAt", sent_at AS "sentAt", read_at AS "readAt",
                related_entity_type AS "relatedEntityType",
                related_entity_id AS "relatedEntityId"
            """,
            {"id": notification_id},
        )
        _audit(
            db,
            actor_id=principal.user_id,
            action="NOTIFICATION_READ",
            entity_type="ADMIN_NOTIFICATION",
            entity_id=notification_id,
        )
        code = settings.constants.notification_read
        _command_complete(
            db,
            principal.user_id,
            operation,
            idempotency_key or "",
            started,
            code,
            updated,
            200,
        )
        db.commit()
        return success_response(business_code=code, data=updated, settings=settings)
    except Exception:
        db.rollback()
        raise


# Chuyển một AI finding thành resource theo contract Admin.
def _finding_resource(db: Session, finding_id: UUID) -> dict[str, object] | None:
    return query_one(
        db,
        """
        SELECT id AS "findingId", summary, detected_at AS "detectedAt",
            subject_type AS "subjectType", subject_id AS "subjectId",
            requires_instruction AS "requiresInstruction"
        FROM metalift.ai_review_findings WHERE id = :id
        """,
        {"id": finding_id},
    )


# Liệt kê findings AI và lọc findings cần Admin đưa chỉ thị.
@router.get("/ai/findings", response_model=ApiResponse)
def list_ai_findings(
    request: Request,
    principal: Annotated[AuthenticatedPrincipal, Depends(get_global_admin)],
    db: Annotated[Session, Depends(get_db)],
    requires_instruction: Annotated[bool | None, Query(alias="requiresInstruction")] = None,
    from_at: Annotated[OffsetDateTime | None, Query(alias="from")] = None,
    to_at: Annotated[OffsetDateTime | None, Query(alias="to")] = None,
    page: Annotated[int, Query(ge=1)] = 1,
    page_size: Annotated[int, Query(alias="pageSize", ge=1, le=100)] = 20,
) -> ApiResponse:
    settings: Settings = request.app.state.settings
    params: dict[str, object] = {
        "requires_instruction": requires_instruction,
        "from_at": from_at,
        "to_at": to_at,
    }
    where = """(CAST(:requires_instruction AS BOOLEAN) IS NULL
            OR requires_instruction = :requires_instruction)
        AND (CAST(:from_at AS TIMESTAMPTZ) IS NULL OR detected_at >= :from_at)
        AND (CAST(:to_at AS TIMESTAMPTZ) IS NULL OR detected_at <= :to_at)"""
    return _list_response(
        db,
        rows_sql=f"""
            SELECT id AS "findingId", summary, detected_at AS "detectedAt",
                subject_type AS "subjectType", subject_id AS "subjectId",
                requires_instruction AS "requiresInstruction"
            FROM metalift.ai_review_findings WHERE {where}
            ORDER BY detected_at DESC, id LIMIT :limit OFFSET :offset
        """,
        count_sql=f"SELECT count(*) AS total FROM metalift.ai_review_findings WHERE {where}",
        params=params,
        page=page,
        page_size=page_size,
        settings=settings,
    )


# Đọc một finding AI bằng định danh opaque.
@router.get("/ai/findings/{findingId}", response_model=ApiResponse)
def get_ai_finding(
    finding_id: Annotated[UUID, Path(alias="findingId")],
    request: Request,
    principal: Annotated[AuthenticatedPrincipal, Depends(get_global_admin)],
    db: Annotated[Session, Depends(get_db)],
) -> ApiResponse | JSONResponse:
    settings: Settings = request.app.state.settings
    finding = _finding_resource(db, finding_id)
    if finding is None:
        return _resource_not_found(settings)
    return success_response(data=finding, settings=settings)


# Liệt kê request AI và instruction đã lưu nếu có.
@router.get("/ai/instruction-requests", response_model=ApiResponse)
def list_ai_instruction_requests(
    request: Request,
    principal: Annotated[AuthenticatedPrincipal, Depends(get_global_admin)],
    db: Annotated[Session, Depends(get_db)],
    status: Literal["WAITING", "ANSWERED"] = "WAITING",
    finding_id: Annotated[UUID | None, Query(alias="findingId")] = None,
    from_at: Annotated[OffsetDateTime | None, Query(alias="from")] = None,
    to_at: Annotated[OffsetDateTime | None, Query(alias="to")] = None,
    page: Annotated[int, Query(ge=1)] = 1,
    page_size: Annotated[int, Query(alias="pageSize", ge=1, le=100)] = 20,
) -> ApiResponse:
    settings: Settings = request.app.state.settings
    params: dict[str, object] = {
        "status": status,
        "finding_id": finding_id,
        "from_at": from_at,
        "to_at": to_at,
    }
    where = """r.status = :status AND (CAST(:finding_id AS UUID) IS NULL
            OR r.finding_id = :finding_id)
        AND (CAST(:from_at AS TIMESTAMPTZ) IS NULL OR r.requested_at >= :from_at)
        AND (CAST(:to_at AS TIMESTAMPTZ) IS NULL OR r.requested_at <= :to_at)"""
    source = f"""FROM metalift.ai_instruction_requests r
        JOIN metalift.ai_review_findings f ON f.id = r.finding_id
        LEFT JOIN metalift.admin_instructions i ON i.request_id = r.id WHERE {where}"""
    rows_sql = f"""
        SELECT r.id AS "requestId",
            jsonb_build_object('findingId', f.id, 'summary', f.summary,
                'detectedAt', f.detected_at, 'subjectType', f.subject_type,
                'subjectId', f.subject_id,
                'requiresInstruction', f.requires_instruction) AS finding,
            r.question, r.requested_at AS "requestedAt", r.status,
            CASE WHEN i.id IS NULL THEN NULL ELSE jsonb_build_object(
                'instructionId', i.id, 'requestId', i.request_id,
                'content', i.content, 'issuedBy', i.issued_by, 'issuedAt', i.issued_at)
            END AS instruction
        {source}
        ORDER BY r.requested_at DESC, r.id LIMIT :limit OFFSET :offset
    """
    return _list_response(
        db,
        rows_sql=rows_sql,
        count_sql=f"SELECT count(*) AS total {source}",
        params=params,
        page=page,
        page_size=page_size,
        settings=settings,
    )


# Đọc một yêu cầu AI cùng finding và chỉ thị nếu đã được trả lời.
@router.get("/ai/instruction-requests/{requestId}", response_model=ApiResponse)
def get_ai_instruction_request(
    request_id: Annotated[UUID, Path(alias="requestId")],
    request: Request,
    principal: Annotated[AuthenticatedPrincipal, Depends(get_global_admin)],
    db: Annotated[Session, Depends(get_db)],
) -> ApiResponse | JSONResponse:
    settings: Settings = request.app.state.settings
    row = query_one(
        db,
        """
        SELECT r.id AS "requestId",
            jsonb_build_object('findingId', f.id, 'summary', f.summary,
                'detectedAt', f.detected_at, 'subjectType', f.subject_type,
                'subjectId', f.subject_id,
                'requiresInstruction', f.requires_instruction) AS finding,
            r.question, r.requested_at AS "requestedAt", r.status,
            CASE WHEN i.id IS NULL THEN NULL ELSE jsonb_build_object(
                'instructionId', i.id, 'requestId', i.request_id, 'content', i.content,
                'issuedBy', i.issued_by, 'issuedAt', i.issued_at) END AS instruction
        FROM metalift.ai_instruction_requests r
        JOIN metalift.ai_review_findings f ON f.id = r.finding_id
        LEFT JOIN metalift.admin_instructions i ON i.request_id = r.id
        WHERE r.id = :id
        """,
        {"id": request_id},
    )
    if row is None:
        return _resource_not_found(settings)
    return success_response(data=row, settings=settings)


# Lưu một chỉ thị Admin, chuyển request sang ANSWERED và ghi outbox.
@router.post(
    "/ai/instruction-requests/{requestId}/instructions",
    response_model=ApiResponse,
    status_code=201,
)
def issue_ai_instruction(
    request_id: Annotated[UUID, Path(alias="requestId")],
    payload: AdminInstructionCommand,
    request: Request,
    principal: Annotated[AuthenticatedPrincipal, Depends(get_global_admin)],
    db: Annotated[Session, Depends(get_db)],
    idempotency_key: Annotated[str | None, Header(alias="Idempotency-Key")] = None,
) -> ApiResponse | JSONResponse:
    settings: Settings = request.app.state.settings
    return _issue_instruction_command(request_id, payload, db, principal, idempotency_key, settings)


# Tạo instruction và hàng outbox bền vững trong cùng transaction.
def _issue_instruction_command(
    request_id: UUID,
    payload: AdminInstructionCommand,
    db: Session,
    principal: AuthenticatedPrincipal,
    idempotency_key: str | None,
    settings: Settings,
) -> ApiResponse | JSONResponse:
    if not payload.content.strip():
        return error_response(
            status_code=422,
            business_code=settings.constants.ai_instruction_empty,
            message="Nội dung chỉ thị không được để trống.",
            settings=settings,
        )
    key_error = _validate_idempotency_key(idempotency_key, settings)
    if key_error:
        return key_error
    operation = "admin.ai_instruction"
    started = _command_start(
        db,
        principal.user_id,
        operation,
        idempotency_key or "",
        payload.model_dump(mode="json") | {"requestId": str(request_id)},
        settings,
    )
    if isinstance(started, JSONResponse):
        db.rollback()
        return started
    if started is not None:
        db.rollback()
        return _replayed_response(started, settings)
    try:
        instruction_request = query_one(
            db,
            "SELECT id, status FROM metalift.ai_instruction_requests WHERE id = :id FOR UPDATE",
            {"id": request_id},
        )
        if instruction_request is None:
            db.rollback()
            return error_response(
                status_code=404,
                business_code=settings.constants.ai_request_not_found,
                message="Không tìm thấy yêu cầu chỉ thị AI.",
                settings=settings,
            )
        if instruction_request["status"] != "WAITING":
            db.rollback()
            return error_response(
                status_code=409,
                business_code=settings.constants.ai_request_not_waiting,
                message="Yêu cầu AI đã được trả lời hoặc không còn chờ.",
                settings=settings,
            )
        instruction = query_one(
            db,
            """
            INSERT INTO metalift.admin_instructions (request_id, content, issued_by)
            VALUES (:request_id, :content, :issued_by)
            RETURNING id AS "instructionId", request_id AS "requestId",
                content, issued_by AS "issuedBy", issued_at AS "issuedAt"
            """,
            {
                "request_id": request_id,
                "content": payload.content,
                "issued_by": principal.user_id,
            },
        )
        if instruction is None:
            raise RuntimeError("Không tạo được chỉ thị Admin.")
        execute_query(
            db,
            "UPDATE metalift.ai_instruction_requests SET status = 'ANSWERED' WHERE id = :id",
            {"id": request_id},
        )
        execute_query(
            db,
            "INSERT INTO metalift.ai_instruction_outbox (instruction_id) VALUES (:id)",
            {"id": instruction["instructionId"]},
        )
        _audit(
            db,
            actor_id=principal.user_id,
            action="AI_INSTRUCTION_ISSUED",
            entity_type="ADMIN_INSTRUCTION",
            entity_id=instruction["instructionId"],
        )
        code = settings.constants.ai_instruction_created
        _command_complete(
            db,
            principal.user_id,
            operation,
            idempotency_key or "",
            started,
            code,
            instruction,
            201,
        )
        db.commit()
        return success_response(business_code=code, data=instruction, settings=settings)
    except IntegrityError:
        db.rollback()
        return error_response(
            status_code=409,
            business_code=settings.constants.ai_request_not_waiting,
            message="Yêu cầu AI đã có chỉ thị được lưu.",
            settings=settings,
        )
    except Exception:
        db.rollback()
        raise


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
        """
        DELETE FROM metalift.api_idempotency
        WHERE actor_id = :actor_id AND expires_at <= clock_timestamp()
        """,
        {"actor_id": actor_id},
    )
    inserted = query_one(
        db,
        """
        INSERT INTO metalift.api_idempotency
            (actor_id, operation, idempotency_key, request_hash, expires_at)
        VALUES (:actor_id, :operation, :idempotency_key, :request_hash,
            clock_timestamp() + make_interval(hours => :ttl_hours))
        ON CONFLICT (actor_id, operation, idempotency_key) DO UPDATE SET
            request_hash = EXCLUDED.request_hash,
            response_status = NULL, response_data = NULL,
            created_at = clock_timestamp(), expires_at = EXCLUDED.expires_at
        WHERE metalift.api_idempotency.expires_at <= clock_timestamp()
        RETURNING request_hash
        """,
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
        """
        SELECT request_hash, response_status, response_data
        FROM metalift.api_idempotency
        WHERE actor_id = :actor_id AND operation = :operation
            AND idempotency_key = :idempotency_key
        FOR UPDATE
        """,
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
        """
        UPDATE metalift.api_idempotency
        SET response_status = :response_status,
            response_data = CAST(:response_data AS jsonb)
        WHERE actor_id = :actor_id AND operation = :operation
            AND idempotency_key = :idempotency_key AND response_status IS NULL
        RETURNING 1
        """,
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
