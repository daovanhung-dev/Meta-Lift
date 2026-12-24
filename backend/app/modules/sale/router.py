"""Các command Sale tối thiểu được Admin đọc và giám sát."""

import json
import re
from datetime import UTC, date, datetime
from typing import Annotated, Literal
from uuid import UUID

from fastapi import APIRouter, Depends, Header, Path, Request
from fastapi.responses import JSONResponse
from pydantic import BaseModel, ConfigDict, Field, model_validator
from sqlalchemy.exc import IntegrityError
from sqlalchemy.orm import Session

from app.core.config import Settings
from app.core.database import execute_query, get_db, query_many, query_one
from app.core.responses import ApiResponse, error_response, success_response
from app.core.security.authorization import AuthenticatedPrincipal, get_active_sale
from app.modules.admin.shared import (
    _command_complete,
    _command_start,
    _replayed_response,
    _validate_idempotency_key,
)
from app.modules.auth.api_au01_login.validate import normalize_identifier
from app.modules.guest.shared import enqueue_initial_survey_notifications

router = APIRouter(prefix="/sale", tags=["sale"])


# Kiểm tra dữ liệu khách lưu trong yêu cầu hợp đồng.
class ContractCustomerInput(BaseModel):
    model_config = ConfigDict(extra="forbid", populate_by_name=True)

    full_name: str = Field(alias="fullName", min_length=1, max_length=255)
    age: int = Field(ge=0, le=120)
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
    age: int = Field(ge=0, le=120)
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
        if self.consented_at is not None and (
            self.consented_at.tzinfo is None or self.consented_at.utcoffset() is None
        ):
            raise ValueError("consentedAt phải có UTC offset.")
        if self.kind == "MESSAGE" and self.channel not in {"SMS", "ZALO"}:
            raise ValueError("Tin nhắn chỉ hỗ trợ SMS hoặc ZALO.")
        if self.kind == "CALL" and self.channel not in {"PHONE", "IN_APP_CALL"}:
            raise ValueError("Cuộc gọi chỉ hỗ trợ PHONE hoặc IN_APP_CALL.")
        if not (self.content_text and self.content_text.strip()) and self.audio_ref is None:
            raise ValueError("Cần nội dung chữ hoặc audioRef hợp lệ.")
        if self.audio_ref is not None and (
            self.channel != "IN_APP_CALL"
            or not self.consent_captured
            or self.consented_at is None
            or self.consented_at > self.occurred_at
        ):
            raise ValueError("Ghi âm cần cuộc gọi trong app và consent hợp lệ.")
        if self.content_text is not None:
            self.content_text = self.content_text.strip() or None
        return self


# Kiểm tra yêu cầu tạo hợp đồng từ một Lead thuộc Sale hiện tại.
class CreateContractRequest(BaseModel):
    model_config = ConfigDict(extra="forbid", populate_by_name=True)

    lead_id: UUID = Field(alias="leadId")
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
    photo_ids: list[UUID] = Field(alias="photoIds", min_length=1, max_length=20)

    # Từ chối thời điểm thiếu offset/tương lai và photo ID bị lặp.
    @model_validator(mode="after")
    def validate_confirmation(self) -> "ConfirmSigningRequest":
        if self.signed_at.tzinfo is None or self.signed_at.utcoffset() is None:
            raise ValueError("signedAt phải có UTC offset.")
        if self.signed_at > datetime.now(UTC):
            raise ValueError("signedAt không được ở tương lai.")
        if len(set(self.photo_ids)) != len(self.photo_ids):
            raise ValueError("photoIds không được trùng.")
        return self


# Kiểm tra tài khoản Customer được yêu cầu liên kết với Project.
class CustomerProjectLinkRequest(BaseModel):
    model_config = ConfigDict(extra="forbid", populate_by_name=True)

    customer_account_id: UUID = Field(alias="customerAccountId")


# Kiểm tra payload bàn giao Project tới hàng đợi Admin.
class ProjectRequestCreate(BaseModel):
    model_config = ConfigDict(extra="forbid", populate_by_name=True)

    project_id: UUID = Field(alias="projectId")
    owner_details: dict[str, object] = Field(alias="ownerDetails", min_length=1)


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


# Ghi Lead do Sale tiếp nhận sau khi kiểm tra trùng số điện thoại trong scope.
@router.post("/leads", response_model=ApiResponse, status_code=201)
def create_lead(
    payload: CreateLeadRequest,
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
        "sale.create_lead",
        idempotency_key,
        payload.model_dump(mode="json"),
    )
    if replay is not None:
        return replay
    try:
        duplicate = query_one(
            db,
            """SELECT id FROM metalift.leads
               WHERE sale_id = :sale_id AND phone = :phone
               LIMIT 1 FOR UPDATE""",
            {"sale_id": principal.user_id, "phone": payload.phone},
        )
        if duplicate is not None:
            db.rollback()
            return error_response(
                status_code=409,
                business_code=settings.constants.resource_conflict,
                message="Sale đã có Lead dùng số điện thoại này.",
                settings=settings,
            )
        lead = query_one(
            db,
            """INSERT INTO metalift.leads
               (sale_id, phone, full_name, age, address, objective, initial_potential)
               VALUES (:sale_id, :phone, :full_name, :age, :address, :objective, :potential)
               RETURNING id AS "leadId", sale_id AS "saleId", phone, full_name AS "fullName",
                         age, address, objective, initial_potential AS "initialPotential",
                         created_at AS "createdAt", updated_at AS "updatedAt""",
            {
                "sale_id": principal.user_id,
                "phone": payload.phone,
                "full_name": payload.full_name,
                "age": payload.age,
                "address": payload.address,
                "objective": payload.objective,
                "potential": payload.initial_potential,
            },
        )
        if lead is None or key is None:
            raise RuntimeError("Không tạo được Lead.")
        _audit_sale(db, principal.user_id, "LEAD_CREATED", "LEAD", lead["leadId"])
        _command_complete(
            db,
            principal.user_id,
            "sale.create_lead",
            key,
            None,
            settings.constants.created,
            lead,
            201,
        )
        db.commit()
        return success_response(
            business_code=settings.constants.created, data=lead, settings=settings
        )
    except IntegrityError:
        db.rollback()
        return error_response(
            status_code=409,
            business_code=settings.constants.resource_conflict,
            message="Lead đang có dữ liệu xung đột.",
            settings=settings,
        )
    except Exception:
        db.rollback()
        raise


# Cập nhật các trường nguồn Lead mà không ghi đè insight do hệ thống tạo.
@router.patch("/leads/{leadId}", response_model=ApiResponse)
def update_lead(
    lead_id: Annotated[UUID, Path(alias="leadId")],
    payload: UpdateLeadRequest,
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
        "sale.update_lead",
        idempotency_key,
        payload.model_dump(mode="json", exclude_unset=True) | {"leadId": str(lead_id)},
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
            return error_response(status_code=404, settings=settings)
        values = payload.model_dump(mode="python", by_alias=False, exclude_unset=True)
        fields = {
            "phone": values.get("phone"),
            "full_name": values.get("full_name"),
            "age": values.get("age"),
            "address": values.get("address"),
            "objective": values.get("objective"),
            "initial_potential": values.get("initial_potential"),
        }
        updated = query_one(
            db,
            """UPDATE metalift.leads SET
                 phone = coalesce(:phone, phone), full_name = coalesce(:full_name, full_name),
                 age = coalesce(:age, age), address = coalesce(:address, address),
                 objective = coalesce(:objective, objective),
                 initial_potential = coalesce(:initial_potential, initial_potential),
                 updated_at = clock_timestamp()
               WHERE id = :lead_id AND sale_id = :sale_id
               RETURNING id AS "leadId", sale_id AS "saleId", phone, full_name AS "fullName",
                         age, address, objective, initial_potential AS "initialPotential",
                         created_at AS "createdAt", updated_at AS "updatedAt""",
            {**fields, "lead_id": lead_id, "sale_id": principal.user_id},
        )
        if updated is None or key is None:
            raise RuntimeError("Không cập nhật được Lead.")
        _audit_sale(db, principal.user_id, "LEAD_UPDATED", "LEAD", lead_id)
        _command_complete(
            db,
            principal.user_id,
            "sale.update_lead",
            key,
            None,
            settings.constants.success,
            updated,
            200,
        )
        db.commit()
        return success_response(data=updated, settings=settings)
    except IntegrityError:
        db.rollback()
        return error_response(
            status_code=409, business_code=settings.constants.resource_conflict, settings=settings
        )
    except Exception:
        db.rollback()
        raise


# Ghi nội dung cuộc gọi/tin nhắn và báo rõ phân tích chưa có worker.
@router.post("/leads/{leadId}/conversations", response_model=ApiResponse, status_code=202)
def create_conversation(
    lead_id: Annotated[UUID, Path(alias="leadId")],
    payload: CreateConversationRequest,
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
        "sale.create_conversation",
        idempotency_key,
        payload.model_dump(mode="json") | {"leadId": str(lead_id)},
    )
    if replay is not None:
        return replay
    if payload.audio_ref is not None:
        db.rollback()
        return error_response(
            status_code=503,
            business_code=settings.constants.system_unavailable,
            message="Dịch vụ media/ghi âm chưa được cấu hình; audioRef chưa được lưu.",
            settings=settings,
        )
    try:
        lead = query_one(
            db,
            "SELECT id FROM metalift.leads WHERE id = :lead_id AND sale_id = :sale_id FOR UPDATE",
            {"lead_id": lead_id, "sale_id": principal.user_id},
        )
        if lead is None:
            db.rollback()
            return error_response(status_code=404, settings=settings)
        communication = query_one(
            db,
            """INSERT INTO metalift.lead_communications
               (lead_id, sale_id, sender_user_id, kind, channel, direction, occurred_at,
                content_text, analysis_status)
               VALUES (:lead_id, :sale_id, :sale_id, :kind, :channel, 'OUTBOUND',
                       :occurred_at, :content_text, 'UNAVAILABLE')
               RETURNING id AS "communicationId", lead_id AS "leadId", sale_id AS "saleId",
                         kind, channel, direction, occurred_at AS "occurredAt",
                         content_text AS "contentText", recording_status AS "recordingStatus",
                         analysis_status AS "analysisStatus", created_at AS "createdAt""",
            {
                "lead_id": lead_id,
                "sale_id": principal.user_id,
                "kind": payload.kind,
                "channel": payload.channel,
                "occurred_at": payload.occurred_at,
                "content_text": payload.content_text,
            },
        )
        if communication is None or key is None:
            raise RuntimeError("Không lưu được giao tiếp.")
        _audit_sale(
            db,
            principal.user_id,
            "LEAD_COMMUNICATION_RECORDED",
            "LEAD_COMMUNICATION",
            communication["communicationId"],
        )
        response_data = {
            "conversation": communication,
            "operationId": communication["communicationId"],
            "analysisStatus": "UNAVAILABLE",
        }
        _command_complete(
            db,
            principal.user_id,
            "sale.create_conversation",
            key,
            None,
            settings.constants.created,
            response_data,
            202,
        )
        db.commit()
        return success_response(
            business_code=settings.constants.created,
            message="Đã lưu hội thoại; phân tích AI chưa được cấu hình.",
            data=response_data,
            settings=settings,
        )
    except IntegrityError:
        db.rollback()
        return error_response(
            status_code=409, business_code=settings.constants.resource_conflict, settings=settings
        )
    except Exception:
        db.rollback()
        raise


# Tạo yêu cầu hợp đồng từ Lead đang thuộc quyền Sale.
@router.post("/contract-creation-requests", response_model=ApiResponse, status_code=201)
def create_contract_request(
    payload: CreateContractRequest,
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
        "sale.create_contract_request",
        idempotency_key,
        payload.model_dump(mode="json"),
    )
    if replay is not None:
        return replay
    try:
        lead = query_one(
            db,
            "SELECT id FROM metalift.leads WHERE id = :lead_id AND sale_id = :sale_id FOR UPDATE",
            {"lead_id": payload.lead_id, "sale_id": principal.user_id},
        )
        if lead is None:
            db.rollback()
            return error_response(status_code=404, settings=settings)
        existing = query_one(
            db,
            """SELECT id FROM metalift.contract_creation_requests
               WHERE lead_id = :lead_id AND status IN ('PENDING', 'APPROVED') LIMIT 1""",
            {"lead_id": payload.lead_id},
        )
        if existing is not None:
            db.rollback()
            return error_response(
                status_code=409,
                business_code=settings.constants.resource_conflict,
                message="Lead đã có yêu cầu hợp đồng đang được xử lý.",
                settings=settings,
            )
        customer = payload.customer
        created = query_one(
            db,
            """INSERT INTO metalift.contract_creation_requests
               (lead_id, sale_id, customer_name, customer_age, national_id,
                customer_address, service_name)
               VALUES (:lead_id, :sale_id, :customer_name, :customer_age, :national_id,
                       :customer_address, :service_name)
               RETURNING id AS "requestId", lead_id AS "leadId", sale_id AS "saleId",
                         customer_name AS "customerName", status, submitted_at AS "submittedAt""",
            {
                "lead_id": payload.lead_id,
                "sale_id": principal.user_id,
                "customer_name": customer.full_name,
                "customer_age": customer.age,
                "national_id": customer.national_id,
                "customer_address": customer.address,
                "service_name": customer.service_name,
            },
        )
        if created is None or key is None:
            raise RuntimeError("Không tạo được yêu cầu hợp đồng.")
        _audit_sale(
            db,
            principal.user_id,
            "CONTRACT_REQUEST_CREATED",
            "CONTRACT_REQUEST",
            created["requestId"],
        )
        _command_complete(
            db,
            principal.user_id,
            "sale.create_contract_request",
            key,
            None,
            settings.constants.created,
            created,
            201,
        )
        db.commit()
        return success_response(
            business_code=settings.constants.created, data=created, settings=settings
        )
    except IntegrityError:
        db.rollback()
        return error_response(
            status_code=409, business_code=settings.constants.resource_conflict, settings=settings
        )
    except Exception:
        db.rollback()
        raise


# Bổ sung toàn bộ snapshot khách theo yêu cầu Admin đang ở NEEDS_INFO.
@router.post("/contract-creation-requests/{requestId}/resubmissions", response_model=ApiResponse)
def resubmit_contract_request(
    request_id: Annotated[UUID, Path(alias="requestId")],
    payload: ContractCustomerInput,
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
        "sale.resubmit_contract_request",
        idempotency_key,
        payload.model_dump(mode="json") | {"requestId": str(request_id)},
    )
    if replay is not None:
        return replay
    try:
        contract_request = query_one(
            db,
            """SELECT id, status FROM metalift.contract_creation_requests
               WHERE id = :request_id AND sale_id = :sale_id FOR UPDATE""",
            {"request_id": request_id, "sale_id": principal.user_id},
        )
        if contract_request is None:
            db.rollback()
            return error_response(status_code=404, settings=settings)
        if contract_request["status"] != "NEEDS_INFO":
            db.rollback()
            return error_response(
                status_code=409,
                business_code=settings.constants.resource_state_conflict,
                message="Yêu cầu hợp đồng không chờ bổ sung.",
                settings=settings,
            )
        customer = payload
        updated = query_one(
            db,
            """UPDATE metalift.contract_creation_requests
               SET customer_name = :customer_name, customer_age = :customer_age,
                   national_id = :national_id, customer_address = :customer_address,
                   service_name = :service_name, status = 'PENDING', decision = NULL,
                   reason = NULL, decided_by = NULL, decided_at = NULL
               WHERE id = :request_id
               RETURNING id AS "requestId", lead_id AS "leadId", sale_id AS "saleId",
                         customer_name AS "customerName", status, submitted_at AS "submittedAt""",
            {
                "request_id": request_id,
                "customer_name": customer.full_name,
                "customer_age": customer.age,
                "national_id": customer.national_id,
                "customer_address": customer.address,
                "service_name": customer.service_name,
            },
        )
        if updated is None or key is None:
            raise RuntimeError("Không gửi lại được yêu cầu hợp đồng.")
        _audit_sale(
            db, principal.user_id, "CONTRACT_REQUEST_RESUBMITTED", "CONTRACT_REQUEST", request_id
        )
        _command_complete(
            db,
            principal.user_id,
            "sale.resubmit_contract_request",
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


# Lập lịch ký sau khi Admin đã duyệt và tạo hồ sơ hợp đồng thực tế.
@router.post("/contract-creation-requests/{requestId}/signing-records", response_model=ApiResponse)
def schedule_contract_signing(
    request_id: Annotated[UUID, Path(alias="requestId")],
    payload: SigningScheduleRequest,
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
        "sale.schedule_contract_signing",
        idempotency_key,
        payload.model_dump(mode="json") | {"requestId": str(request_id)},
    )
    if replay is not None:
        return replay
    try:
        contract_request = query_one(
            db,
            """SELECT id, lead_id, sale_id, status FROM metalift.contract_creation_requests
               WHERE id = :request_id AND sale_id = :sale_id FOR UPDATE""",
            {"request_id": request_id, "sale_id": principal.user_id},
        )
        if contract_request is None:
            db.rollback()
            return error_response(status_code=404, settings=settings)
        if contract_request["status"] != "APPROVED":
            db.rollback()
            return error_response(
                status_code=409,
                business_code=settings.constants.resource_state_conflict,
                message="Chỉ yêu cầu hợp đồng đã duyệt mới được lập lịch ký.",
                settings=settings,
            )
        contract = query_one(
            db,
            """INSERT INTO metalift.contracts (request_id, lead_id, sale_id, status)
               VALUES (:request_id, :lead_id, :sale_id, 'PENDING_SIGNATURE')
               ON CONFLICT (request_id) DO NOTHING
               RETURNING id""",
            {
                "request_id": request_id,
                "lead_id": contract_request["lead_id"],
                "sale_id": principal.user_id,
            },
        )
        if contract is None:
            db.rollback()
            return error_response(
                status_code=409,
                business_code=settings.constants.resource_conflict,
                message="Hợp đồng đã có lịch ký.",
                settings=settings,
            )
        signing = query_one(
            db,
            """INSERT INTO metalift.contract_signing_records (contract_id, planned_date)
               VALUES (:contract_id, :planned_date)
               RETURNING id AS "recordId", contract_id AS "contractId",
                         planned_date AS "plannedDate", status""",
            {"contract_id": contract["id"], "planned_date": payload.planned_date},
        )
        execute_query(
            db,
            """INSERT INTO metalift.contract_status_history
               (contract_id, previous_status, new_status, actor_id, reason)
               VALUES (:contract_id, NULL, 'PENDING_SIGNATURE', :actor_id,
                       'Sale scheduled signing')""",
            {"contract_id": contract["id"], "actor_id": principal.user_id},
        )
        if signing is None or key is None:
            raise RuntimeError("Không tạo được lịch ký.")
        result = {**signing, "status": "SCHEDULED"}
        _audit_sale(db, principal.user_id, "CONTRACT_SIGNING_SCHEDULED", "CONTRACT", contract["id"])
        _command_complete(
            db,
            principal.user_id,
            "sale.schedule_contract_signing",
            key,
            None,
            settings.constants.success,
            result,
            200,
        )
        db.commit()
        return success_response(data=result, settings=settings)
    except IntegrityError:
        db.rollback()
        return error_response(
            status_code=409, business_code=settings.constants.resource_conflict, settings=settings
        )
    except Exception:
        db.rollback()
        raise


# Xác nhận hợp đồng đã ký chỉ khi ảnh được lưu và thuộc đúng SigningRecord.
@router.post("/signing-records/{recordId}/confirm", response_model=ApiResponse)
def confirm_contract_signing(
    record_id: Annotated[UUID, Path(alias="recordId")],
    payload: ConfirmSigningRequest,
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
        "sale.confirm_contract_signing",
        idempotency_key,
        payload.model_dump(mode="json") | {"recordId": str(record_id)},
    )
    if replay is not None:
        return replay
    try:
        signing = query_one(
            db,
            """SELECT sr.id AS record_id, sr.status AS signing_status, sr.contract_id,
                      c.status AS contract_status, c.request_id, c.lead_id, c.sale_id,
                      cr.customer_name, cr.customer_age, cr.national_id,
                      cr.customer_address, cr.service_name, l.phone
               FROM metalift.contract_signing_records sr
               JOIN metalift.contracts c ON c.id = sr.contract_id
               JOIN metalift.contract_creation_requests cr ON cr.id = c.request_id
               JOIN metalift.leads l ON l.id = c.lead_id
               WHERE sr.id = :record_id AND c.sale_id = :sale_id
               FOR UPDATE OF sr, c""",
            {"record_id": record_id, "sale_id": principal.user_id},
        )
        if signing is None:
            db.rollback()
            return error_response(status_code=404, settings=settings)
        if (
            signing["signing_status"] != "SCHEDULED"
            or signing["contract_status"] != "PENDING_SIGNATURE"
        ):
            db.rollback()
            return error_response(
                status_code=409,
                business_code=settings.constants.resource_state_conflict,
                settings=settings,
            )
        evidence = query_many(
            db,
            """SELECT id FROM metalift.contract_signing_evidence
               WHERE signing_record_id = :record_id AND id = ANY(CAST(:photo_ids AS UUID[]))""",
            {"record_id": record_id, "photo_ids": payload.photo_ids},
        )
        if len(evidence) != len(payload.photo_ids):
            db.rollback()
            return error_response(
                status_code=409,
                business_code=settings.constants.resource_state_conflict,
                message="Cần ít nhất một ảnh đã lưu thành công và thuộc đúng lịch ký.",
                settings=settings,
            )
        customer = query_one(
            db,
            """INSERT INTO metalift.customers
               (source_lead_id, full_name, phone, age, address, national_id, service_name)
               VALUES (:lead_id, :full_name, :phone, :age, :address, :national_id, :service_name)
               ON CONFLICT (source_lead_id) DO NOTHING
               RETURNING id AS "customerId""",
            {
                "lead_id": signing["lead_id"],
                "full_name": signing["customer_name"],
                "phone": signing["phone"],
                "age": signing["customer_age"],
                "address": signing["customer_address"],
                "national_id": signing["national_id"],
                "service_name": signing["service_name"],
            },
        )
        if customer is None:
            customer = query_one(
                db,
                """SELECT id AS "customerId"
                   FROM metalift.customers WHERE source_lead_id = :lead_id FOR UPDATE""",
                {"lead_id": signing["lead_id"]},
            )
        if customer is None:
            raise RuntimeError("Không tạo hoặc đọc được hồ sơ Customer.")
        project = query_one(
            db,
            """INSERT INTO metalift.projects
               (sale_id, customer_id, stage, owner_full_name, owner_phone, owner_address,
                owner_age, owner_national_id, owner_service_name)
               VALUES (:sale_id, :customer_id, 'HANDOVER', :owner_full_name, :owner_phone,
                       :owner_address, :owner_age, :owner_national_id, :owner_service_name)
               RETURNING id AS "projectId", stage, created_at AS "createdAt""",
            {
                "sale_id": principal.user_id,
                "customer_id": customer["customerId"],
                "owner_full_name": signing["customer_name"],
                "owner_phone": signing["phone"],
                "owner_address": signing["customer_address"],
                "owner_age": signing["customer_age"],
                "owner_national_id": signing["national_id"],
                "owner_service_name": signing["service_name"],
            },
        )
        if project is None:
            raise RuntimeError("Không tạo được Project sau khi xác nhận ký.")
        execute_query(
            db,
            """UPDATE metalift.contract_signing_records
               SET status = 'CONFIRMED', signed_at = :signed_at,
                   confirmed_at = clock_timestamp(), confirmed_by = :actor_id,
                   updated_at = clock_timestamp() WHERE id = :record_id""",
            {"signed_at": payload.signed_at, "actor_id": principal.user_id, "record_id": record_id},
        )
        execute_query(
            db,
            """UPDATE metalift.contracts
               SET status = 'SIGNED', customer_id = :customer_id, project_id = :project_id,
                   updated_at = clock_timestamp() WHERE id = :contract_id""",
            {
                "customer_id": customer["customerId"],
                "project_id": project["projectId"],
                "contract_id": signing["contract_id"],
            },
        )
        execute_query(
            db,
            """INSERT INTO metalift.contract_status_history
               (contract_id, previous_status, new_status, actor_id, reason)
               VALUES (:contract_id, 'PENDING_SIGNATURE', 'SIGNED', :actor_id,
                       'Sale confirmed signed contract with stored evidence')""",
            {"contract_id": signing["contract_id"], "actor_id": principal.user_id},
        )
        _audit_sale(db, principal.user_id, "CONTRACT_SIGNED", "CONTRACT", signing["contract_id"])
        result = {
            "signingRecord": {
                "recordId": record_id,
                "contractId": signing["contract_id"],
                "signedAt": payload.signed_at,
                "confirmedAt": datetime.now(UTC),
                "status": "CONFIRMED",
            },
            "projectId": project["projectId"],
            "customerId": customer["customerId"],
        }
        if key is None:
            raise RuntimeError("Thiếu idempotency key sau validation.")
        _command_complete(
            db,
            principal.user_id,
            "sale.confirm_contract_signing",
            key,
            None,
            settings.constants.success,
            result,
            200,
        )
        db.commit()
        return success_response(data=result, settings=settings)
    except IntegrityError:
        db.rollback()
        return error_response(
            status_code=409, business_code=settings.constants.resource_conflict, settings=settings
        )
    except Exception:
        db.rollback()
        raise


# Liên kết account CUSTOMER đã xác minh số điện thoại với Project của Sale.
@router.post("/projects/{projectId}/customer-links", response_model=ApiResponse, status_code=201)
def link_customer_account(
    project_id: Annotated[UUID, Path(alias="projectId")],
    payload: CustomerProjectLinkRequest,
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
        "sale.link_customer_account",
        idempotency_key,
        payload.model_dump(mode="json") | {"projectId": str(project_id)},
    )
    if replay is not None:
        return replay
    project = query_one(
        db,
        """SELECT p.id, p.customer_id, c.phone
           FROM metalift.projects p JOIN metalift.customers c ON c.id = p.customer_id
           WHERE p.id = :project_id AND p.sale_id = :sale_id FOR UPDATE OF p""",
        {"project_id": project_id, "sale_id": principal.user_id},
    )
    if project is None:
        db.rollback()
        return error_response(status_code=404, settings=settings)
    account = query_one(
        db,
        """SELECT id, role, phone, phone_verified_at FROM metalift.user_accounts
           WHERE id = :account_id FOR UPDATE""",
        {"account_id": payload.customer_account_id},
    )
    if (
        account is None
        or account["role"] != "CUSTOMER"
        or account["phone_verified_at"] is None
        or account["phone"] != project["phone"]
    ):
        db.rollback()
        return error_response(
            status_code=409,
            business_code=settings.constants.resource_state_conflict,
            message="Account Customer chưa xác minh hoặc số điện thoại không khớp hồ sơ hợp đồng.",
            settings=settings,
        )
    try:
        linked = query_one(
            db,
            """INSERT INTO metalift.project_customer_links
               (project_id, customer_id, customer_account_id, linked_by, verified_at)
               VALUES (:project_id, :customer_id, :account_id, :actor_id, :verified_at)
               ON CONFLICT (project_id) DO NOTHING
               RETURNING id AS "linkId", project_id AS "projectId",
                         customer_id AS "customerId", customer_account_id AS "customerAccountId",
                         linked_at AS "linkedAt""",
            {
                "project_id": project_id,
                "customer_id": project["customer_id"],
                "account_id": account["id"],
                "actor_id": principal.user_id,
                "verified_at": account["phone_verified_at"],
            },
        )
        if linked is None:
            db.rollback()
            return error_response(
                status_code=409,
                business_code=settings.constants.resource_conflict,
                settings=settings,
            )
        execute_query(
            db,
            """UPDATE metalift.customers
               SET customer_account_id = :account_id, updated_at = clock_timestamp()
               WHERE id = :customer_id AND customer_account_id IS NULL""",
            {"account_id": account["id"], "customer_id": project["customer_id"]},
        )
        enqueue_initial_survey_notifications(db, project_id=project_id, settings=settings)
        _audit_sale(db, principal.user_id, "CUSTOMER_PROJECT_LINKED", "PROJECT", project_id)
        if key is None:
            raise RuntimeError("Thiếu idempotency key sau validation.")
        _command_complete(
            db,
            principal.user_id,
            "sale.link_customer_account",
            key,
            None,
            settings.constants.created,
            linked,
            201,
        )
        db.commit()
        return success_response(
            business_code=settings.constants.created, data=linked, settings=settings
        )
    except IntegrityError:
        db.rollback()
        return error_response(
            status_code=409, business_code=settings.constants.resource_conflict, settings=settings
        )
    except Exception:
        db.rollback()
        raise


# Gửi yêu cầu bàn giao sau khi Customer account đã được liên kết với Project.
@router.post("/project-requests", response_model=ApiResponse, status_code=201)
def create_project_request(
    payload: ProjectRequestCreate,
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
        "sale.create_project_request",
        idempotency_key,
        payload.model_dump(mode="json"),
    )
    if replay is not None:
        return replay
    try:
        project = query_one(
            db,
            """SELECT p.id, p.customer_id FROM metalift.projects p
               WHERE p.id = :project_id AND p.sale_id = :sale_id FOR UPDATE""",
            {"project_id": payload.project_id, "sale_id": principal.user_id},
        )
        if project is None:
            db.rollback()
            return error_response(status_code=404, settings=settings)
        link = query_one(
            db,
            """SELECT id, customer_id, customer_account_id
               FROM metalift.project_customer_links
               WHERE project_id = :project_id LIMIT 1""",
            {"project_id": payload.project_id},
        )
        if link is None:
            db.rollback()
            return error_response(
                status_code=409,
                business_code=settings.constants.resource_state_conflict,
                message="Cần liên kết tài khoản Customer trước khi bàn giao Project.",
                settings=settings,
            )
        created = query_one(
            db,
            """INSERT INTO metalift.project_requests
               (project_id, sale_id, owner_details)
               VALUES (:project_id, :sale_id, CAST(:owner_details AS jsonb))
               RETURNING id AS "requestId", project_id AS "projectId", sale_id AS "saleId",
                         owner_details AS "ownerDetails", status, submitted_at AS "submittedAt""",
            {
                "project_id": payload.project_id,
                "sale_id": principal.user_id,
                "owner_details": json.dumps(payload.owner_details, ensure_ascii=False),
            },
        )
        if created is None or key is None:
            raise RuntimeError("Không tạo được yêu cầu bàn giao.")
        execute_query(
            db,
            """INSERT INTO metalift.handover_supports
               (project_id, customer_account_id, started_by)
               VALUES (:project_id, :customer_account_id, :started_by)
               ON CONFLICT (project_id) DO NOTHING""",
            {
                "project_id": payload.project_id,
                "customer_account_id": link["customer_account_id"],
                "started_by": principal.user_id,
            },
        )
        _audit_sale(
            db,
            principal.user_id,
            "PROJECT_HANDOVER_SUBMITTED",
            "PROJECT_REQUEST",
            created["requestId"],
        )
        _command_complete(
            db,
            principal.user_id,
            "sale.create_project_request",
            key,
            None,
            settings.constants.created,
            created,
            201,
        )
        db.commit()
        return success_response(
            business_code=settings.constants.created, data=created, settings=settings
        )
    except IntegrityError:
        db.rollback()
        return error_response(
            status_code=409, business_code=settings.constants.resource_conflict, settings=settings
        )
    except Exception:
        db.rollback()
        raise
