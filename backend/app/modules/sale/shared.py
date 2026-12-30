"""Các command Sale tối thiểu được Admin đọc và giám sát."""

import re
from datetime import UTC, date, datetime, timedelta
from typing import Literal
from uuid import UUID

from fastapi.responses import JSONResponse
from pydantic import BaseModel, ConfigDict, Field, model_validator
from sqlalchemy.orm import Session

from app.core.config import Settings
from app.core.database import execute_query, query_many, query_one
from app.modules.admin.shared import (
    _command_start,
    _replayed_response,
    _validate_idempotency_key,
)
from app.modules.auth.api_au01_login.validate import normalize_identifier


# Kiểm tra dữ liệu khách lưu trong yêu cầu hợp đồng.
class ContractCustomerInput(BaseModel):
    model_config = ConfigDict(extra="forbid", populate_by_name=True)

    full_name: str = Field(alias="fullName", min_length=1, max_length=255)
    age: int = Field(ge=1, le=120)
    national_id: str = Field(alias="nationalId", min_length=9, max_length=12)
    address: str = Field(min_length=1, max_length=4000)
    service_name: str = Field(alias="serviceName", min_length=1, max_length=255)

    # Chuẩn hóa chuỗi và giới hạn CCCD theo số chữ số mà contract chấp nhận.
    @model_validator(mode="after")
    def normalize_customer(self) -> "ContractCustomerInput":
        self.full_name = self.full_name.strip()
        self.address = self.address.strip()
        self.service_name = self.service_name.strip()
        if not self.full_name or not self.address or not self.service_name:
            raise ValueError("Thông tin khách hàng không được rỗng.")
        if not re.fullmatch(r"(?:\d{9}|\d{12})", self.national_id):
            raise ValueError("nationalId phải gồm 9 hoặc 12 chữ số.")
        return self


# Kiểm tra request tạo Lead theo hợp đồng API Sale.
class CreateLeadRequest(BaseModel):
    model_config = ConfigDict(extra="forbid", populate_by_name=True)

    phone: str = Field(min_length=8, max_length=16)
    full_name: str = Field(alias="fullName", min_length=1, max_length=255)
    age: int = Field(ge=1, le=120)
    address: str = Field(min_length=1, max_length=4000)
    objective: str = Field(min_length=1, max_length=4000)
    initial_potential: Literal["HOT", "WARM", "COOL", "COLD", "UNKNOWN", "NOT_INTERESTED"] = Field(
        alias="initialPotential"
    )

    # Chuẩn hóa phone và chuỗi hồ sơ trước khi tạo bản ghi Lead.
    @model_validator(mode="after")
    def normalize_lead(self) -> "CreateLeadRequest":
        self.phone = normalize_identifier(self.phone)
        self.full_name = self.full_name.strip()
        self.address = self.address.strip()
        self.objective = self.objective.strip()
        if (
            not self.phone.startswith("+")
            or not self.full_name
            or not self.address
            or not self.objective
        ):
            raise ValueError("Hồ sơ Lead cần số điện thoại và thông tin không rỗng.")
        return self


# Kiểm tra các trường Lead Sale được phép cập nhật.
class UpdateLeadRequest(BaseModel):
    model_config = ConfigDict(extra="forbid", populate_by_name=True)

    phone: str | None = Field(default=None, min_length=8, max_length=16)
    full_name: str | None = Field(default=None, alias="fullName", min_length=1, max_length=255)
    age: int | None = Field(default=None, ge=0, le=120)
    address: str | None = Field(default=None, min_length=1, max_length=4000)
    objective: str | None = Field(default=None, min_length=1, max_length=4000)
    initial_potential: (
        Literal["HOT", "WARM", "COOL", "COLD", "UNKNOWN", "NOT_INTERESTED"] | None
    ) = Field(default=None, alias="initialPotential")
    care_status: Literal["NEW", "CARING", "AGREED_TO_SIGN", "NOT_INTERESTED"] | None = Field(
        default=None, alias="careStatus"
    )

    # Từ chối payload rỗng và chuẩn hóa định danh nếu được gửi lên.
    @model_validator(mode="after")
    def normalize_patch(self) -> "UpdateLeadRequest":
        if not self.model_fields_set:
            raise ValueError("Cần ít nhất một trường để cập nhật.")
        if self.phone is not None:
            self.phone = normalize_identifier(self.phone)
            if not self.phone.startswith("+"):
                raise ValueError("phone phải là số hợp lệ.")
        for field_name in ("full_name", "address", "objective"):
            value = getattr(self, field_name)
            if value is not None:
                cleaned = value.strip()
                if not cleaned:
                    raise ValueError("Trường văn bản không được rỗng.")
                setattr(self, field_name, cleaned)
        return self


# Kiểm tra nội dung và consent khi Sale ghi nhận cuộc gọi hoặc tin nhắn.
class CreateConversationRequest(BaseModel):
    model_config = ConfigDict(extra="forbid", populate_by_name=True)

    kind: Literal["CALL", "MESSAGE"]
    channel: Literal["PHONE", "SMS", "ZALO", "IN_APP_CALL"]
    occurred_at: datetime = Field(alias="occurredAt")
    content_text: str | None = Field(default=None, alias="contentText", max_length=20000)
    audio_ref: str | None = Field(default=None, alias="audioRef", max_length=512)
    consent_captured: bool = Field(default=False, alias="consentCaptured")
    consented_at: datetime | None = Field(default=None, alias="consentedAt")

    # Bảo đảm thời gian có offset và kênh khớp với loại liên lạc.
    @model_validator(mode="after")
    def validate_conversation(self) -> "CreateConversationRequest":
        if self.occurred_at.tzinfo is None or self.occurred_at.utcoffset() is None:
            raise ValueError("occurredAt phải có UTC offset.")
        server_now = datetime.now(UTC)
        tolerance = timedelta(seconds=Settings.constants.client_clock_skew_tolerance_seconds)
        if self.occurred_at > server_now + tolerance:
            raise ValueError("occurredAt không được ở tương lai.")
        if self.occurred_at > server_now:
            self.occurred_at = server_now
        if self.consented_at is not None and (
            self.consented_at.tzinfo is None or self.consented_at.utcoffset() is None
        ):
            raise ValueError("consentedAt phải có UTC offset.")
        if self.kind == "MESSAGE" and self.channel not in {"SMS", "ZALO"}:
            raise ValueError("Tin nhắn chỉ hỗ trợ SMS hoặc ZALO.")
        if self.kind == "CALL" and self.channel not in {"PHONE", "IN_APP_CALL"}:
            raise ValueError("Cuộc gọi chỉ hỗ trợ PHONE hoặc IN_APP_CALL.")
        if self.content_text is not None:
            self.content_text = self.content_text.strip() or None
        return self


# Kiểm tra yêu cầu tạo hợp đồng từ một Lead thuộc Sale hiện tại.
class CreateContractRequest(BaseModel):
    model_config = ConfigDict(extra="forbid", populate_by_name=True)

    lead_id: UUID = Field(alias="leadId")
    quotation_id: UUID | None = Field(default=None, alias="quotationId")
    customer: ContractCustomerInput


# Kiểm tra lịch ký dự kiến không nằm trong quá khứ.
class SigningScheduleRequest(BaseModel):
    model_config = ConfigDict(extra="forbid", populate_by_name=True)

    planned_date: date = Field(alias="plannedDate")

    # Từ chối ngày ký đã qua theo ngày UTC của hệ thống.
    @model_validator(mode="after")
    def validate_planned_date(self) -> "SigningScheduleRequest":
        if self.planned_date < datetime.now(UTC).date():
            raise ValueError("plannedDate không được ở quá khứ.")
        return self


# Kiểm tra xác nhận ký có thời điểm hợp lệ và ít nhất một ảnh.
class ConfirmSigningRequest(BaseModel):
    model_config = ConfigDict(extra="forbid", populate_by_name=True)

    signed_at: datetime = Field(alias="signedAt")
    photo_ids: list[UUID] = Field(alias="photoIds", max_length=20)

    # Từ chối thời điểm thiếu offset/tương lai và photo ID bị lặp.
    @model_validator(mode="after")
    def validate_confirmation(self) -> "ConfirmSigningRequest":
        if len(set(self.photo_ids)) != len(self.photo_ids):
            raise ValueError("photoIds không được trùng.")
        return self


# Kiểm tra tài khoản Customer được yêu cầu liên kết với Project.
class CustomerProjectLinkRequest(BaseModel):
    model_config = ConfigDict(extra="forbid", populate_by_name=True)

    customer_account_id: UUID = Field(alias="customerAccountId")


# Kiểm tra thông tin chủ nhà có thể dùng để bàn giao cho Admin.
class OwnerDetailsInput(BaseModel):
    model_config = ConfigDict(extra="forbid", populate_by_name=True)

    full_name: str = Field(alias="fullName", min_length=1, max_length=255)
    phone: str = Field(min_length=8, max_length=16)
    address: str = Field(min_length=1, max_length=4000)
    age: int | None = Field(default=None, ge=0, le=120)
    national_id: str | None = Field(default=None, alias="nationalId", min_length=9, max_length=12)
    service_name: str | None = Field(default=None, alias="serviceName", max_length=255)
    notes: str | None = Field(default=None, max_length=4000)

    # Chuẩn hóa phone E.164 và giới hạn CCCD ở hai độ dài hợp đồng cho phép.
    @model_validator(mode="after")
    def validate_owner_details(self) -> "OwnerDetailsInput":
        self.full_name = self.full_name.strip()
        self.address = self.address.strip()
        self.phone = normalize_identifier(self.phone)
        if not self.full_name or not self.address or not self.phone.startswith("+"):
            raise ValueError("Chủ nhà cần họ tên, địa chỉ và số điện thoại hợp lệ.")
        if self.national_id is not None and not re.fullmatch(r"(?:\d{9}|\d{12})", self.national_id):
            raise ValueError("nationalId phải gồm 9 hoặc 12 chữ số.")
        for field_name in ("service_name", "notes"):
            value = getattr(self, field_name)
            if value is not None:
                setattr(self, field_name, value.strip() or None)
        return self


# Kiểm tra payload bàn giao Project tới hàng đợi Admin.
class ProjectRequestCreate(BaseModel):
    model_config = ConfigDict(extra="forbid", populate_by_name=True)

    project_id: UUID = Field(alias="projectId")
    owner_details: OwnerDetailsInput = Field(alias="ownerDetails")


# Bắt đầu một command idempotent hoặc trả kết quả request đã hoàn tất.
def _begin_command(
    db: Session,
    settings: Settings,
    actor_id: UUID,
    operation: str,
    key: str | None,
    payload: dict[str, object],
) -> tuple[str | None, JSONResponse | None]:
    key_error = _validate_idempotency_key(key, settings)
    if key_error:
        db.rollback()
        return None, key_error
    started = _command_start(db, actor_id, operation, key or "", payload, settings)
    if isinstance(started, JSONResponse):
        db.rollback()
        return None, started
    if started is not None:
        db.rollback()
        return None, _replayed_response(started, settings)
    return key, None


# Ghi audit metadata gọn trong cùng transaction với command Sale.
def _audit_sale(
    db: Session,
    actor_id: UUID,
    action: str,
    entity_type: str,
    entity_id: UUID,
) -> None:
    execute_query(
        db,
        """INSERT INTO metalift.audit_events
           (actor_id, actor_role, action, entity_type, entity_id)
           VALUES (:actor_id, 'SALE', :action, :entity_type, :entity_id)""",
        {
            "actor_id": actor_id,
            "action": action,
            "entity_type": entity_type,
            "entity_id": entity_id,
        },
    )


# Tạo metadata phân trang theo envelope chung của API.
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


# Trả danh sách đã phân trang bằng câu truy vấn và bộ đếm cùng điều kiện lọc.
def _list_response(
    db: Session,
    *,
    rows_sql: str,
    count_sql: str,
    params: dict[str, object],
    page: int,
    page_size: int,
) -> tuple[list[dict[str, object]], dict[str, dict[str, int]]]:
    total_row = query_one(db, count_sql, params)
    total = int(total_row["total"]) if total_row is not None else 0
    rows = query_many(
        db,
        rows_sql,
        {**params, "limit": page_size, "offset": (page - 1) * page_size},
    )
    return rows, _page_meta(page, page_size, total)


# Che CCCD trước khi đưa thông tin chủ sở hữu vào response Sale.
def _owner_details(row: dict[str, object] | None) -> dict[str, object] | None:
    if row is None:
        return None
    national_id = row.get("nationalId")
    masked_id = "********" + national_id[-4:] if isinstance(national_id, str) else None
    return {
        "fullName": row.get("fullName"),
        "phone": row.get("phone"),
        "address": row.get("address"),
        "age": row.get("age"),
        "nationalIdMasked": masked_id,
        "serviceName": row.get("serviceName"),
        "notes": row.get("notes"),
    }


# Ghi audit sự kiện đọc một tài nguyên Sale trong transaction hiện tại.
def _audit_sale_read(
    db: Session,
    actor_id: UUID,
    action: str,
    entity_type: str,
    entity_id: UUID,
) -> None:
    execute_query(
        db,
        """INSERT INTO metalift.audit_events
           (actor_id, actor_role, action, entity_type, entity_id)
           VALUES (:actor_id, 'SALE', :action, :entity_type, :entity_id)""",
        {
            "actor_id": actor_id,
            "action": action,
            "entity_type": entity_type,
            "entity_id": entity_id,
        },
    )
