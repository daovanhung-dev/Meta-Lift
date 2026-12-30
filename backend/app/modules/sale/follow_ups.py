"""Các API quản lý lịch chăm sóc lại (follow-up) của Sale."""

from datetime import UTC, datetime
from typing import Annotated, Literal
from uuid import UUID

from fastapi import Depends, Header, Path, Query, Request
from fastapi.responses import JSONResponse
from pydantic import BaseModel, ConfigDict, Field, model_validator
from sqlalchemy.orm import Session

from app.core.database import execute_query, get_db, query_one
from app.core.responses import ApiResponse, error_response, success_response
from app.core.security.authorization import AuthenticatedPrincipal, get_active_sale
from app.modules.admin.shared import _command_complete
from app.modules.sale.shared import _audit_sale, _begin_command, _list_response


# Kiểm tra dữ liệu tạo lịch hẹn chăm sóc lại cho một Lead thuộc Sale.
class CreateFollowUpRequest(BaseModel):
    model_config = ConfigDict(extra="forbid", populate_by_name=True)

    scheduled_at: datetime = Field(alias="scheduledAt")
    purpose: str = Field(min_length=1, max_length=2000)

    # Bảo đảm thời gian hẹn có UTC offset và nằm ở tương lai.
    @model_validator(mode="after")
    def validate_follow_up(self) -> "CreateFollowUpRequest":
        self.purpose = self.purpose.strip()
        if not self.purpose:
            raise ValueError("Mục đích chăm sóc lại không được rỗng.")
        if self.scheduled_at.tzinfo is None or self.scheduled_at.utcoffset() is None:
            raise ValueError("scheduledAt phải có UTC offset.")
        if self.scheduled_at <= datetime.now(UTC):
            raise ValueError("scheduledAt phải nằm ở tương lai.")
        return self


# Kiểm tra cập nhật trạng thái hoàn thành hoặc hủy lịch chăm sóc lại.
class UpdateFollowUpRequest(BaseModel):
    model_config = ConfigDict(extra="forbid", populate_by_name=True)

    status: Literal["COMPLETED", "CANCELLED"]
    reason: str | None = Field(default=None, max_length=2000)
    related_communication_id: UUID | None = Field(default=None, alias="relatedCommunicationId")

    # Chuẩn hóa lý do nếu có trước khi ghi lịch sử thay đổi.
    @model_validator(mode="after")
    def normalize_reason(self) -> "UpdateFollowUpRequest":
        if self.reason is not None:
            self.reason = self.reason.strip() or None
        return self


# Liệt kê các lịch chăm sóc lại của một Lead thuộc phạm vi Sale hiện tại.
def list_sale_lead_follow_ups(
    lead_id: Annotated[UUID, Path(alias="leadId")],
    request: Request,
    principal: Annotated[AuthenticatedPrincipal, Depends(get_active_sale)],
    db: Annotated[Session, Depends(get_db)],
    status: Literal["SCHEDULED", "COMPLETED", "CANCELLED"] | None = None,
    page: Annotated[int, Query(ge=1)] = 1,
    page_size: Annotated[int, Query(alias="pageSize", ge=1, le=100)] = 20,
) -> ApiResponse | JSONResponse:
    settings = request.app.state.settings
    lead = query_one(
        db,
        "SELECT id FROM metalift.leads WHERE id = :lead_id AND sale_id = :sale_id",
        {"lead_id": lead_id, "sale_id": principal.user_id},
    )
    if lead is None:
        return error_response(
            status_code=404,
            business_code=settings.constants.resource_not_found,
            message="Không tìm thấy Lead trong phạm vi Sale.",
            settings=settings,
        )
    source = """FROM metalift.lead_follow_ups f
      WHERE f.lead_id = :lead_id AND f.sale_id = :sale_id
        AND (CAST(:status AS TEXT) IS NULL OR f.status = :status)"""
    rows_sql = (
        """SELECT f.id AS "followUpId", f.lead_id AS "leadId", f.sale_id AS "saleId",
          f.scheduled_at AS "scheduledAt", f.purpose, f.status,
          f.completed_at AS "completedAt", f.notified_at AS "notifiedAt",
          f.related_communication_id AS "relatedCommunicationId",
          (f.status = 'SCHEDULED' AND f.scheduled_at < clock_timestamp()) AS "isOverdue",
          f.created_at AS "createdAt", f.updated_at AS "updatedAt" """
        + source
        + """ ORDER BY CASE WHEN f.status = 'SCHEDULED' THEN 0 ELSE 1 END,
              f.scheduled_at ASC, f.id DESC LIMIT :limit OFFSET :offset"""
    )
    rows, meta = _list_response(
        db,
        rows_sql=rows_sql,
        count_sql="SELECT count(*) AS total " + source,
        params={"lead_id": lead_id, "sale_id": principal.user_id, "status": status},
        page=page,
        page_size=page_size,
    )
    return success_response(data=rows, meta=meta, settings=settings)


# Tạo lịch chăm sóc lại mới để worker tự động nhắc Sale đúng giờ hẹn.
def create_sale_lead_follow_up(
    lead_id: Annotated[UUID, Path(alias="leadId")],
    payload: CreateFollowUpRequest,
    request: Request,
    principal: Annotated[AuthenticatedPrincipal, Depends(get_active_sale)],
    db: Annotated[Session, Depends(get_db)],
    idempotency_key: Annotated[str | None, Header(alias="Idempotency-Key")] = None,
) -> ApiResponse | JSONResponse:
    settings = request.app.state.settings
    key, replay = _begin_command(
        db,
        settings,
        principal.user_id,
        "sale.create_lead_follow_up",
        idempotency_key,
        payload.model_dump(mode="json") | {"leadId": str(lead_id)},
    )
    if replay is not None:
        return replay
    try:
        lead = query_one(
            db,
            "SELECT id FROM metalift.leads WHERE id = :lead_id AND sale_id = :sale_id FOR UPDATE",
            {"lead_id": lead_id, "sale_id": principal.user_id},
        )
        if lead is None:
            db.rollback()
            return error_response(
                status_code=404,
                business_code=settings.constants.resource_not_found,
                message="Không tìm thấy Lead trong phạm vi Sale.",
                settings=settings,
            )
        row = query_one(
            db,
            """INSERT INTO metalift.lead_follow_ups
               (lead_id, sale_id, scheduled_at, purpose, status)
               VALUES (:lead_id, :sale_id, :scheduled_at, :purpose, 'SCHEDULED')
               RETURNING id AS "followUpId", lead_id AS "leadId", sale_id AS "saleId",
                         scheduled_at AS "scheduledAt", purpose, status,
                         completed_at AS "completedAt", notified_at AS "notifiedAt",
                         related_communication_id AS "relatedCommunicationId",
                         FALSE AS "isOverdue", created_at AS "createdAt",
                         updated_at AS "updatedAt" """,
            {
                "lead_id": lead_id,
                "sale_id": principal.user_id,
                "scheduled_at": payload.scheduled_at,
                "purpose": payload.purpose,
            },
        )
        if row is None or key is None:
            raise RuntimeError("Không tạo được lịch chăm sóc lại.")
        execute_query(
            db,
            """INSERT INTO metalift.lead_follow_up_events
               (follow_up_id, actor_id, previous_status, new_status, reason)
               VALUES (:follow_up_id, :actor_id, NULL, 'SCHEDULED', :reason)""",
            {
                "follow_up_id": row["followUpId"],
                "actor_id": principal.user_id,
                "reason": payload.purpose,
            },
        )
        _audit_sale(
            db,
            principal.user_id,
            "LEAD_FOLLOW_UP_CREATED",
            "LEAD_FOLLOW_UP",
            row["followUpId"],
        )
        _command_complete(
            db,
            principal.user_id,
            "sale.create_lead_follow_up",
            key,
            None,
            settings.constants.created,
            row,
            201,
        )
        db.commit()
        return success_response(
            business_code=settings.constants.created, data=row, settings=settings
        )
    except Exception:
        db.rollback()
        raise


# Cập nhật trạng thái hoàn thành hoặc hủy cho một lịch chăm sóc lại của Sale.
def update_sale_follow_up(
    follow_up_id: Annotated[UUID, Path(alias="followUpId")],
    payload: UpdateFollowUpRequest,
    request: Request,
    principal: Annotated[AuthenticatedPrincipal, Depends(get_active_sale)],
    db: Annotated[Session, Depends(get_db)],
    idempotency_key: Annotated[str | None, Header(alias="Idempotency-Key")] = None,
) -> ApiResponse | JSONResponse:
    settings = request.app.state.settings
    key, replay = _begin_command(
        db,
        settings,
        principal.user_id,
        "sale.update_lead_follow_up",
        idempotency_key,
        payload.model_dump(mode="json") | {"followUpId": str(follow_up_id)},
    )
    if replay is not None:
        return replay
    try:
        current = query_one(
            db,
            """SELECT id, lead_id, sale_id, status
               FROM metalift.lead_follow_ups
               WHERE id = :follow_up_id AND sale_id = :sale_id FOR UPDATE""",
            {"follow_up_id": follow_up_id, "sale_id": principal.user_id},
        )
        if current is None:
            db.rollback()
            return error_response(
                status_code=404,
                business_code=settings.constants.resource_not_found,
                message="Không tìm thấy lịch chăm sóc lại.",
                settings=settings,
            )
        if current["status"] != "SCHEDULED":
            db.rollback()
            return error_response(
                status_code=409,
                business_code=settings.constants.resource_state_conflict,
                message="Lịch chăm sóc lại đã kết thúc hoặc bị hủy.",
                settings=settings,
            )
        if payload.related_communication_id is not None:
            communication = query_one(
                db,
                """SELECT id FROM metalift.lead_communications
                   WHERE id = :comm_id AND lead_id = :lead_id AND sale_id = :sale_id""",
                {
                    "comm_id": payload.related_communication_id,
                    "lead_id": current["lead_id"],
                    "sale_id": principal.user_id,
                },
            )
            if communication is None:
                db.rollback()
                return error_response(
                    status_code=422,
                    business_code=settings.constants.invalid_field,
                    message="Hội thoại liên kết không thuộc Lead này.",
                    settings=settings,
                )
        updated = query_one(
            db,
            """UPDATE metalift.lead_follow_ups
               SET status = :status,
                   completed_at = CASE WHEN :status = 'COMPLETED'
                       THEN clock_timestamp() ELSE NULL END,
                   related_communication_id = COALESCE(:comm_id, related_communication_id),
                   updated_at = clock_timestamp()
               WHERE id = :follow_up_id
               RETURNING id AS "followUpId", lead_id AS "leadId", sale_id AS "saleId",
                         scheduled_at AS "scheduledAt", purpose, status,
                         completed_at AS "completedAt", notified_at AS "notifiedAt",
                         related_communication_id AS "relatedCommunicationId",
                         FALSE AS "isOverdue", created_at AS "createdAt",
                         updated_at AS "updatedAt" """,
            {
                "status": payload.status,
                "comm_id": payload.related_communication_id,
                "follow_up_id": follow_up_id,
            },
        )
        if updated is None or key is None:
            raise RuntimeError("Không cập nhật được lịch chăm sóc lại.")
        execute_query(
            db,
            """INSERT INTO metalift.lead_follow_up_events
               (follow_up_id, actor_id, previous_status, new_status, reason)
               VALUES (:follow_up_id, :actor_id, :prev_status, :new_status, :reason)""",
            {
                "follow_up_id": follow_up_id,
                "actor_id": principal.user_id,
                "prev_status": current["status"],
                "new_status": payload.status,
                "reason": payload.reason,
            },
        )
        _audit_sale(
            db,
            principal.user_id,
            f"LEAD_FOLLOW_UP_{payload.status}",
            "LEAD_FOLLOW_UP",
            follow_up_id,
        )
        _command_complete(
            db,
            principal.user_id,
            "sale.update_lead_follow_up",
            key,
            None,
            settings.constants.success,
            updated,
            200,
        )
        db.commit()
        return success_response(data=updated, settings=settings)
    except Exception:
        db.rollback()
        raise
