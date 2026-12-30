"""Các command Engineer thuộc assignment hiện hành."""

import json
import math
from datetime import UTC, date, datetime, time, timedelta
from decimal import Decimal
from typing import Annotated, Literal
from uuid import UUID
from zoneinfo import ZoneInfo

from fastapi import APIRouter, Body, Depends, Header, Path, Request
from fastapi.responses import JSONResponse
from pydantic import BaseModel, ConfigDict, Field, model_validator
from sqlalchemy.exc import IntegrityError
from sqlalchemy.orm import Session

from app.core.config import Settings
from app.core.database import execute_query, get_db, query_many, query_one
from app.core.responses import ApiResponse, error_response, success_response
from app.core.security.authorization import AuthenticatedPrincipal, get_active_technician
from app.modules.admin.shared import (
    _command_complete,
    _command_start,
    _replayed_response,
    _validate_idempotency_key,
)
from app.modules.guest.shared import enqueue_initial_survey_notifications

router = APIRouter(prefix="/engineer", tags=["engineer"])


# Kiểm tra lịch khảo sát mới của một Project được phân công.
class VisitScheduleCreate(BaseModel):
    model_config = ConfigDict(extra="forbid", populate_by_name=True)

    site_id: UUID = Field(alias="siteId")
    scheduled_at: datetime = Field(alias="scheduledAt")
    purpose: Literal["INITIAL_SURVEY", "PIT", "CONSTRUCTION_CHECK"]

    # Từ chối lịch thiếu offset hoặc thời điểm không còn ở tương lai.
    @model_validator(mode="after")
    def validate_schedule(self) -> "VisitScheduleCreate":
        if self.scheduled_at.tzinfo is None or self.scheduled_at.utcoffset() is None:
            raise ValueError("scheduledAt phải có UTC offset.")
        if self.scheduled_at <= datetime.now(UTC):
            raise ValueError("scheduledAt phải ở tương lai.")
        return self


# Kiểm tra yêu cầu đổi hoặc hủy một lịch khảo sát đang hoạt động.
class ScheduleChangeCreate(BaseModel):
    model_config = ConfigDict(extra="forbid", populate_by_name=True)

    requested_action: Literal["RESCHEDULE", "CANCEL"] = Field(alias="requestedAction")
    reason: str = Field(min_length=1, max_length=2000)
    requested_datetime: datetime | None = Field(default=None, alias="requestedDateTime")

    # Bảo đảm thời điểm đổi lịch chỉ có offset và không nằm trong quá khứ.
    @model_validator(mode="after")
    def validate_change(self) -> "ScheduleChangeCreate":
        self.reason = self.reason.strip()
        if not self.reason:
            raise ValueError("reason không được rỗng.")
        if self.requested_action == "RESCHEDULE":
            if self.requested_datetime is None:
                raise ValueError("requestedDateTime bắt buộc khi đổi lịch.")
            if (
                self.requested_datetime.tzinfo is None
                or self.requested_datetime.utcoffset() is None
            ):
                raise ValueError("requestedDateTime phải có UTC offset.")
            if self.requested_datetime <= datetime.now(UTC):
                raise ValueError("requestedDateTime phải ở tương lai.")
        elif self.requested_datetime is not None:
            raise ValueError("requestedDateTime chỉ gửi khi đổi lịch.")
        return self


# Kiểm tra thời điểm ghi nhận Kỹ thuật đến công trình.
class SiteVisitCreate(BaseModel):
    model_config = ConfigDict(extra="forbid", populate_by_name=True)

    visited_at: datetime | None = Field(default=None, alias="visitedAt")

    # Bảo đảm visitedAt có timezone nếu client cung cấp.
    @model_validator(mode="after")
    def validate_visit_time(self) -> "SiteVisitCreate":
        if self.visited_at is not None and (
            self.visited_at.tzinfo is None or self.visited_at.utcoffset() is None
        ):
            raise ValueError("visitedAt phải có UTC offset.")
        return self


# Kiểm tra nội dung liên hệ do Kỹ thuật thực sự thực hiện.
class TechnicalContactCreate(BaseModel):
    model_config = ConfigDict(extra="forbid", populate_by_name=True)

    channel: Literal["IN_APP_CALL", "PHONE", "MESSAGE", "OTHER"]
    via_app: bool = Field(alias="viaApp")
    occurred_at: datetime = Field(alias="occurredAt")
    connected: bool
    audio_ref: str | None = Field(default=None, alias="audioRef", max_length=512)

    # Chỉ chấp nhận thời điểm hợp lệ và quy tắc call khi có audio reference.
    @model_validator(mode="after")
    def validate_contact(self) -> "TechnicalContactCreate":
        if self.occurred_at.tzinfo is None or self.occurred_at.utcoffset() is None:
            raise ValueError("occurredAt phải có UTC offset.")
        tolerance = timedelta(seconds=Settings.constants.client_clock_skew_tolerance_seconds)
        if self.occurred_at > datetime.now(UTC) + tolerance:
            raise ValueError("occurredAt không được ở tương lai.")
        return self


# Kiểm tra bằng chứng GPS hoặc lý do GPS không khả dụng.
class LocationCheckCreate(BaseModel):
    model_config = ConfigDict(extra="forbid", populate_by_name=True)

    captured_at: datetime | None = Field(default=None, alias="capturedAt")
    latitude: float | None = Field(default=None, ge=-90, le=90)
    longitude: float | None = Field(default=None, ge=-180, le=180)
    accuracy_meters: Decimal | None = Field(default=None, alias="accuracyMeters", ge=0)
    gps_unavailable_reason: str | None = Field(
        default=None, alias="gpsUnavailableReason", max_length=1000
    )
    technician_confirmed_unavailable: bool = Field(
        default=False, alias="technicianConfirmedUnavailable"
    )

    # Kiểm tra tọa độ theo cặp và xác nhận khi GPS thiếu/kém chính xác.
    @model_validator(mode="after")
    def validate_location_evidence(self) -> "LocationCheckCreate":
        if (self.latitude is None) != (self.longitude is None):
            raise ValueError("latitude và longitude phải cùng có hoặc cùng null.")
        has_coordinates = self.latitude is not None and self.longitude is not None
        if has_coordinates:
            if self.captured_at is None or self.accuracy_meters is None:
                raise ValueError("GPS cần capturedAt và accuracyMeters.")
            if self.captured_at.tzinfo is None or self.captured_at.utcoffset() is None:
                raise ValueError("capturedAt phải có UTC offset.")
            low_accuracy = self.accuracy_meters > Settings.constants.gps_max_distance_meters
            reason = self.gps_unavailable_reason.strip() if self.gps_unavailable_reason else None
            if low_accuracy:
                if not reason or not self.technician_confirmed_unavailable:
                    raise ValueError("GPS có độ chính xác kém cần lý do và xác nhận của Kỹ thuật.")
                self.gps_unavailable_reason = reason
            elif reason is not None or self.technician_confirmed_unavailable:
                raise ValueError("Không gửi lý do GPS không khả dụng khi độ chính xác đạt yêu cầu.")
            return self
        reason = self.gps_unavailable_reason.strip() if self.gps_unavailable_reason else None
        if not reason or not self.technician_confirmed_unavailable:
            raise ValueError("GPS thiếu/kém cần lý do và xác nhận của Kỹ thuật.")
        self.gps_unavailable_reason = reason
        return self


# Mô tả một phép đo thực tế có tên, giá trị và đơn vị do kỹ thuật nhập.
class MeasurementInput(BaseModel):
    model_config = ConfigDict(extra="forbid")

    name: str = Field(min_length=1, max_length=255)
    value: Decimal
    unit: str = Field(min_length=1, max_length=64)

    # Chuẩn hóa tên và unit mà không áp đặt ngưỡng kỹ thuật.
    @model_validator(mode="after")
    def normalize_measurement(self) -> "MeasurementInput":
        self.name = self.name.strip()
        self.unit = self.unit.strip()
        if not self.name or not self.unit or not self.value.is_finite():
            raise ValueError("Measurement cần tên, đơn vị và giá trị hữu hạn.")
        return self


# Kiểm tra hiện trạng công trình ghi từ SiteVisit.
class SiteConditionCreate(BaseModel):
    model_config = ConfigDict(extra="forbid", populate_by_name=True)

    measurements: list[MeasurementInput] = Field(min_length=1, max_length=100)
    condition_notes: str = Field(alias="conditionNotes", min_length=1, max_length=10000)

    # Chuẩn hóa ghi chú và không cho danh sách đo trống.
    @model_validator(mode="after")
    def normalize_condition(self) -> "SiteConditionCreate":
        self.condition_notes = self.condition_notes.strip()
        if not self.condition_notes:
            raise ValueError("conditionNotes không được rỗng.")
        return self


# Kiểm tra báo cáo OH do Kỹ thuật lập sau SiteVisit được công nhận.
class ConstructionReportCreate(BaseModel):
    model_config = ConfigDict(extra="forbid", populate_by_name=True)

    oh_completed_at: datetime = Field(alias="ohCompletedAt")
    report_content: str = Field(alias="reportContent", min_length=1, max_length=20000)

    # Yêu cầu mốc OH có offset và không nằm sau thời điểm hiện tại.
    @model_validator(mode="after")
    def validate_report(self) -> "ConstructionReportCreate":
        if self.oh_completed_at.tzinfo is None or self.oh_completed_at.utcoffset() is None:
            raise ValueError("ohCompletedAt phải có UTC offset.")
        tolerance = timedelta(seconds=Settings.constants.client_clock_skew_tolerance_seconds)
        if self.oh_completed_at > datetime.now(UTC) + tolerance:
            raise ValueError("ohCompletedAt không được ở tương lai.")
        self.report_content = self.report_content.strip()
        if not self.report_content:
            raise ValueError("reportContent không được rỗng.")
        return self


# Kiểm tra ngày bắt đầu và số ngày thỏa thuận lắp đặt.
class InstallationAgreement(BaseModel):
    model_config = ConfigDict(extra="forbid", populate_by_name=True)

    agreed_start: date = Field(alias="agreedStart")
    agreed_days: int = Field(alias="agreedDays", gt=0, le=3650)

    # Không nhận ngày thỏa thuận trước ngày hiện tại tại múi giờ nghiệp vụ.
    @model_validator(mode="after")
    def validate_agreement_date(self) -> "InstallationAgreement":
        business_timezone = ZoneInfo(Settings.constants.business_timezone)
        if self.agreed_start < datetime.now(business_timezone).date():
            raise ValueError("agreedStart không được trước ngày hiện tại.")
        return self


# Kiểm tra nhật ký tiến độ lắp đặt không rỗng.
class InstallationProgressCreate(BaseModel):
    model_config = ConfigDict(extra="forbid", populate_by_name=True)

    details: str = Field(min_length=1, max_length=10000)

    # Chuẩn hóa nội dung tiến độ để không lưu chuỗi trắng.
    @model_validator(mode="after")
    def normalize_details(self) -> "InstallationProgressCreate":
        self.details = self.details.strip()
        if not self.details:
            raise ValueError("details không được rỗng.")
        return self


# Nhận danh sách bằng chứng ảnh tùy chọn khi hoàn tất một checklist item lắp đặt.
class ChecklistItemCompletionRequest(BaseModel):
    model_config = ConfigDict(extra="forbid", populate_by_name=True)

    evidence_refs: list[str] = Field(default_factory=list, alias="evidenceRefs", max_length=20)

    # Chuẩn hóa và loại bỏ mã bằng chứng trùng lặp hoặc rỗng.
    @model_validator(mode="after")
    def normalize_evidence(self) -> "ChecklistItemCompletionRequest":
        cleaned = [ref.strip() for ref in self.evidence_refs if ref.strip()]
        if len(cleaned) != len(set(cleaned)):
            raise ValueError("evidenceRefs không được trùng lặp.")
        self.evidence_refs = cleaned
        return self


# Bắt đầu command Engineer với idempotency key của API contract.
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


# Xác nhận Project đang được phân công active cho Technician hiện tại.
def _active_assignment(
    db: Session,
    project_id: UUID,
    technician_id: UUID,
) -> dict[str, object] | None:
    return query_one(
        db,
        """SELECT id FROM metalift.technical_assignments
           WHERE project_id = :project_id AND technician_id = :technician_id
             AND status = 'ACTIVE' FOR UPDATE""",
        {"project_id": project_id, "technician_id": technician_id},
    )


# Ghi audit event của Kỹ thuật cùng transaction với thay đổi nghiệp vụ.
def _audit_engineer(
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
           VALUES (:actor_id, 'TECHNICIAN', :action, :entity_type, :entity_id)""",
        {
            "actor_id": actor_id,
            "action": action,
            "entity_type": entity_type,
            "entity_id": entity_id,
        },
    )


# Tạo một reminder outbox cho mỗi ngày D-3, D-2 và D-1 của lịch.
def _enqueue_visit_reminders(
    db: Session,
    schedule_id: UUID,
    technician_id: UUID,
    scheduled_at: datetime,
    settings: Settings,
) -> None:
    timezone_name = settings.constants.business_timezone
    business_tz = ZoneInfo(timezone_name)
    local_date = scheduled_at.astimezone(business_tz).date()
    now_local = datetime.now(business_tz)
    series = query_one(
        db,
        "INSERT INTO metalift.reminder_series (schedule_id) VALUES (:schedule_id) RETURNING id",
        {"schedule_id": schedule_id},
    )
    if series is None:
        raise RuntimeError("Không tạo được ReminderSeries.")
    for days_before in (3, 2, 1):
        reminder_date = local_date - timedelta(days=days_before)
        reminder_time = datetime.combine(reminder_date, time(9, 0), tzinfo=business_tz)
        if reminder_time > now_local:
            execute_query(
                db,
                """INSERT INTO metalift.reminder_outbox
                   (series_id, recipient_user_id, scheduled_date)
                   VALUES (:series_id, :recipient_id, :scheduled_date)
                   ON CONFLICT (series_id, recipient_user_id, scheduled_date) DO NOTHING""",
                {
                    "series_id": series["id"],
                    "recipient_id": technician_id,
                    "scheduled_date": reminder_date,
                },
            )


# Tạo lịch công trình và ghi reminder outbox nếu là PIT/CONSTRUCTION_CHECK.
@router.post("/projects/{projectId}/visit-schedules", response_model=ApiResponse, status_code=201)
def create_visit_schedule(
    project_id: Annotated[UUID, Path(alias="projectId")],
    payload: VisitScheduleCreate,
    request: Request,
    principal: Annotated[AuthenticatedPrincipal, Depends(get_active_technician)],
    db: Annotated[Session, Depends(get_db)],
    idempotency_key: Annotated[str | None, Header(alias="Idempotency-Key")] = None,
) -> ApiResponse | JSONResponse:
    settings = request.app.state.settings
    key, replay = _begin_command(
        db,
        settings,
        principal.user_id,
        "engineer.create_visit_schedule",
        idempotency_key,
        payload.model_dump(mode="json") | {"projectId": str(project_id)},
    )
    if replay is not None:
        return replay
    try:
        assignment = _active_assignment(db, project_id, principal.user_id)
        site = query_one(
            db,
            """SELECT id, latitude, longitude FROM metalift.sites
               WHERE id = :site_id AND project_id = :project_id FOR UPDATE""",
            {"site_id": payload.site_id, "project_id": project_id},
        )
        if site is None:
            db.rollback()
            return error_response(status_code=404, settings=settings)
        if assignment is None:
            db.rollback()
            return error_response(
                status_code=403,
                business_code=settings.constants.admin_scope_denied,
                message="Project không thuộc assignment ACTIVE của Kỹ thuật hiện tại.",
                settings=settings,
            )
        duplicate = query_one(
            db,
            """SELECT id FROM metalift.visit_schedules
               WHERE site_id = :site_id AND project_id = :project_id
                 AND purpose = :purpose AND scheduled_at = :scheduled_at
                 AND status = 'SCHEDULED' LIMIT 1""",
            {
                "site_id": payload.site_id,
                "project_id": project_id,
                "purpose": payload.purpose,
                "scheduled_at": payload.scheduled_at,
            },
        )
        if duplicate is not None:
            db.rollback()
            return error_response(
                status_code=409,
                business_code=settings.constants.resource_conflict,
                message="Lịch cùng Site, purpose và thời điểm đã tồn tại.",
                settings=settings,
            )
        project = query_one(
            db,
            "SELECT stage FROM metalift.projects WHERE id = :project_id FOR UPDATE",
            {"project_id": project_id},
        )
        if project is None or project["stage"] in {"COMPLETED", "HANDOVER", "INSTALLATION"}:
            db.rollback()
            return error_response(
                status_code=409,
                business_code=settings.constants.resource_state_conflict,
                settings=settings,
            )
        if payload.purpose in {"PIT", "CONSTRUCTION_CHECK"} and (
            site["latitude"] is None or site["longitude"] is None
        ):
            db.rollback()
            return error_response(
                status_code=409,
                business_code=settings.constants.resource_state_conflict,
                message="Site chưa có tọa độ đích cho lịch PIT/kiểm tra.",
                settings=settings,
            )
        schedule = query_one(
            db,
            """INSERT INTO metalift.visit_schedules
               (site_id, project_id, technician_id, scheduled_at, purpose)
               VALUES (:site_id, :project_id, :technician_id, :scheduled_at, :purpose)
               RETURNING id AS "scheduleId", site_id AS "siteId", project_id AS "projectId",
                         technician_id AS "technicianId", scheduled_at AS "scheduledAt",
                         purpose, status, created_at AS "createdAt" """,
            {
                "site_id": payload.site_id,
                "project_id": project_id,
                "technician_id": principal.user_id,
                "scheduled_at": payload.scheduled_at,
                "purpose": payload.purpose,
            },
        )
        if schedule is None or key is None:
            raise RuntimeError("Không tạo được lịch khảo sát.")
        schedule["replacesScheduleId"] = None
        schedule["siteVisitId"] = None
        schedule["reminderSeries"] = None
        if payload.purpose in {"PIT", "CONSTRUCTION_CHECK"}:
            _enqueue_visit_reminders(
                db, schedule["scheduleId"], principal.user_id, payload.scheduled_at, settings
            )
            schedule["reminderSeries"] = query_one(
                db,
                """SELECT rs.status,
                          coalesce(jsonb_agg(ro.scheduled_date ORDER BY ro.scheduled_date),
                                   '[]'::jsonb) AS \"dueLocalDates\",
                          coalesce(jsonb_agg(ro.scheduled_date ORDER BY ro.scheduled_date)
                              FILTER (WHERE ro.status = 'SENT'), '[]'::jsonb)
                              AS \"sentLocalDates\"
                   FROM metalift.reminder_series rs
                   LEFT JOIN metalift.reminder_outbox ro ON ro.series_id = rs.id
                   WHERE rs.schedule_id = :schedule_id AND rs.status = 'ACTIVE'
                   GROUP BY rs.id, rs.status""",
                {"schedule_id": schedule["scheduleId"]},
            )
        elif payload.purpose == "INITIAL_SURVEY":
            enqueue_initial_survey_notifications(
                db,
                project_id=project_id,
                schedule_id=schedule["scheduleId"],
                settings=settings,
            )
            execute_query(
                db,
                """INSERT INTO metalift.sale_notifications
                   (recipient_sale_id, kind, message, reference_type, reference_id)
                   SELECT p.sale_id, 'INITIAL_SURVEY_SCHEDULED',
                          'Lịch khảo sát ban đầu đã được lên lịch cho dự án.',
                          'VISIT_SCHEDULE', :schedule_id
                   FROM metalift.projects p WHERE p.id = :project_id
                   ON CONFLICT DO NOTHING""",
                {"project_id": project_id, "schedule_id": schedule["scheduleId"]},
            )
        execute_query(
            db,
            """INSERT INTO metalift.engineer_notifications
               (recipient_technician_id, kind, message, reference_type, reference_id)
               VALUES (:technician_id, 'VISIT_SCHEDULED',
                       'Lịch công trình mới đã được tạo.', 'VISIT_SCHEDULE', :schedule_id)""",
            {"technician_id": principal.user_id, "schedule_id": schedule["scheduleId"]},
        )
        _audit_engineer(
            db,
            principal.user_id,
            "VISIT_SCHEDULE_CREATED",
            "VISIT_SCHEDULE",
            schedule["scheduleId"],
        )
        _command_complete(
            db,
            principal.user_id,
            "engineer.create_visit_schedule",
            key,
            None,
            settings.constants.schedule_created,
            schedule,
            201,
        )
        db.commit()
        return success_response(
            business_code=settings.constants.schedule_created, data=schedule, settings=settings
        )
    except IntegrityError:
        db.rollback()
        return error_response(
            status_code=409, business_code=settings.constants.resource_conflict, settings=settings
        )
    except Exception:
        db.rollback()
        raise


# Gửi yêu cầu đổi hoặc hủy lịch cho Admin mà chưa sửa lịch hiện hành.
@router.post(
    "/visit-schedules/{scheduleId}/change-requests",
    response_model=ApiResponse,
    status_code=201,
)
def create_schedule_change_request(
    schedule_id: Annotated[UUID, Path(alias="scheduleId")],
    payload: ScheduleChangeCreate,
    request: Request,
    principal: Annotated[AuthenticatedPrincipal, Depends(get_active_technician)],
    db: Annotated[Session, Depends(get_db)],
    idempotency_key: Annotated[str | None, Header(alias="Idempotency-Key")] = None,
) -> ApiResponse | JSONResponse:
    settings = request.app.state.settings
    key, replay = _begin_command(
        db,
        settings,
        principal.user_id,
        "engineer.create_schedule_change_request",
        idempotency_key,
        payload.model_dump(mode="json") | {"scheduleId": str(schedule_id)},
    )
    if replay is not None:
        return replay
    try:
        schedule = query_one(
            db,
            """SELECT vs.id, vs.project_id, vs.site_id, vs.technician_id,
                      vs.scheduled_at, vs.purpose, vs.status, vs.replaces_schedule_id,
                      vs.created_at
               FROM metalift.visit_schedules vs
               WHERE vs.id = :schedule_id FOR UPDATE""",
            {"schedule_id": schedule_id},
        )
        if schedule is None or schedule["technician_id"] != principal.user_id:
            db.rollback()
            return error_response(status_code=404, settings=settings)
        if schedule["status"] != "SCHEDULED" or schedule["scheduled_at"] <= datetime.now(UTC):
            db.rollback()
            return error_response(
                status_code=409,
                business_code=settings.constants.resource_state_conflict,
                settings=settings,
            )
        if _active_assignment(db, schedule["project_id"], principal.user_id) is None:
            db.rollback()
            return error_response(
                status_code=403,
                business_code=settings.constants.admin_scope_denied,
                settings=settings,
            )
        reminder_series = query_one(
            db,
            """SELECT rs.status,
                      coalesce(jsonb_agg(ro.scheduled_date ORDER BY ro.scheduled_date)
                          FILTER (WHERE ro.id IS NOT NULL), '[]'::jsonb) AS "dueLocalDates",
                      coalesce(jsonb_agg(ro.scheduled_date ORDER BY ro.scheduled_date)
                          FILTER (WHERE ro.status = 'SENT'), '[]'::jsonb) AS "sentLocalDates"
               FROM metalift.reminder_series rs
               LEFT JOIN metalift.reminder_outbox ro ON ro.series_id = rs.id
               WHERE rs.schedule_id = :schedule_id
               GROUP BY rs.id, rs.status""",
            {"schedule_id": schedule_id},
        )
        site_visit = query_one(
            db,
            "SELECT id FROM metalift.site_visits WHERE schedule_id = :schedule_id",
            {"schedule_id": schedule_id},
        )
        request_row = query_one(
            db,
            """INSERT INTO metalift.schedule_change_requests
               (schedule_id, project_id, requested_action, requester_id, requester_role,
                reason, requested_datetime)
               VALUES (:schedule_id, :project_id, :action, :requester_id, 'TECHNICIAN',
                       :reason, :requested_datetime)
               RETURNING id AS "requestId", schedule_id AS "scheduleId",
                         project_id AS "projectId", requested_action AS "requestedAction",
                         status, requested_at AS "requestedAt",
                         requested_datetime AS "requestedDateTime", reason,
                         decision_reason AS "decisionReason" """,
            {
                "schedule_id": schedule_id,
                "project_id": schedule["project_id"],
                "action": payload.requested_action,
                "requester_id": principal.user_id,
                "reason": payload.reason,
                "requested_datetime": payload.requested_datetime,
            },
        )
        if request_row is None or key is None:
            raise RuntimeError("Không lưu được yêu cầu đổi lịch.")
        request_row["siteId"] = schedule["site_id"]
        request_row["originalSchedule"] = {
            "scheduleId": schedule["id"],
            "projectId": schedule["project_id"],
            "siteId": schedule["site_id"],
            "technicianId": schedule["technician_id"],
            "scheduledAt": schedule["scheduled_at"],
            "purpose": schedule["purpose"],
            "status": schedule["status"],
            "replacesScheduleId": schedule["replaces_schedule_id"],
            "reminderSeries": reminder_series,
            "siteVisitId": site_visit["id"] if site_visit is not None else None,
            "createdAt": schedule["created_at"],
        }
        execute_query(
            db,
            """INSERT INTO metalift.admin_notifications
               (recipient_admin_id, kind, message, related_entity_type, related_entity_id)
               SELECT a.id, 'SCHEDULE_CHANGE_REQUEST',
                      'Kỹ thuật gửi yêu cầu đổi hoặc hủy lịch khảo sát.',
                      'SCHEDULE_CHANGE_REQUEST', :request_id
               FROM metalift.user_accounts a
               WHERE a.role = 'ADMIN' AND a.admin_scope = 'GLOBAL' AND a.is_active""",
            {"request_id": request_row["requestId"]},
        )
        _audit_engineer(
            db,
            principal.user_id,
            "SCHEDULE_CHANGE_REQUESTED",
            "SCHEDULE_CHANGE_REQUEST",
            request_row["requestId"],
        )
        _command_complete(
            db,
            principal.user_id,
            "engineer.create_schedule_change_request",
            key,
            None,
            settings.constants.created,
            request_row,
            201,
        )
        db.commit()
        return success_response(
            business_code=settings.constants.created,
            data=request_row,
            settings=settings,
        )
    except IntegrityError:
        db.rollback()
        return error_response(
            status_code=409,
            business_code=settings.constants.resource_state_conflict,
            message="Lịch đã có một yêu cầu đổi hoặc hủy đang chờ.",
            settings=settings,
        )
    except Exception:
        db.rollback()
        raise


# Ghi nhận Technician đến theo lịch hiện hành.
@router.post(
    "/visit-schedules/{scheduleId}/site-visits", response_model=ApiResponse, status_code=201
)
def create_site_visit(
    schedule_id: Annotated[UUID, Path(alias="scheduleId")],
    payload: SiteVisitCreate,
    request: Request,
    principal: Annotated[AuthenticatedPrincipal, Depends(get_active_technician)],
    db: Annotated[Session, Depends(get_db)],
    idempotency_key: Annotated[str | None, Header(alias="Idempotency-Key")] = None,
) -> ApiResponse | JSONResponse:
    settings = request.app.state.settings
    key, replay = _begin_command(
        db,
        settings,
        principal.user_id,
        "engineer.create_site_visit",
        idempotency_key,
        payload.model_dump(mode="json") | {"scheduleId": str(schedule_id)},
    )
    if replay is not None:
        return replay
    try:
        schedule = query_one(
            db,
            """SELECT id, project_id, site_id, technician_id, purpose, status
               FROM metalift.visit_schedules WHERE id = :schedule_id FOR UPDATE""",
            {"schedule_id": schedule_id},
        )
        if schedule is None or schedule["technician_id"] != principal.user_id:
            db.rollback()
            return error_response(status_code=404, settings=settings)
        if schedule["status"] != "SCHEDULED":
            db.rollback()
            return error_response(
                status_code=409,
                business_code=settings.constants.resource_state_conflict,
                settings=settings,
            )
        if _active_assignment(db, schedule["project_id"], principal.user_id) is None:
            db.rollback()
            return error_response(
                status_code=403,
                business_code=settings.constants.admin_scope_denied,
                settings=settings,
            )
        review_status = "NOT_REQUIRED" if schedule["purpose"] == "INITIAL_SURVEY" else "PENDING"
        visit = query_one(
            db,
            """INSERT INTO metalift.site_visits
               (schedule_id, project_id, site_id, technician_id, gps_status,
                review_status, visited_at, status)
               VALUES (:schedule_id, :project_id, :site_id, :technician_id, 'MISSING',
                       :review_status, coalesce(:visited_at, clock_timestamp()), 'IN_PROGRESS')
               RETURNING id AS "siteVisitId", project_id AS "projectId", site_id AS "siteId",
                         schedule_id AS "scheduleId", technician_id AS "technicianId",
                         visited_at AS "visitedAt", gps_status AS "gpsStatus",
                         review_status AS "reviewStatus", status""",
            {
                "schedule_id": schedule_id,
                "project_id": schedule["project_id"],
                "site_id": schedule["site_id"],
                "technician_id": principal.user_id,
                "review_status": review_status,
                "visited_at": payload.visited_at,
            },
        )
        if visit is None or key is None:
            raise RuntimeError("Không tạo được SiteVisit.")
        visit_result = {
            "siteVisitId": visit["siteVisitId"],
            "scheduleId": visit["scheduleId"],
            "visitedAt": visit["visitedAt"],
            "status": visit["status"],
            "locationReviewStatus": (
                "NOT_REQUIRED" if review_status == "NOT_REQUIRED" else "NOT_SUBMITTED"
            ),
        }
        _audit_engineer(
            db, principal.user_id, "SITE_VISIT_CREATED", "SITE_VISIT", visit["siteVisitId"]
        )
        _command_complete(
            db,
            principal.user_id,
            "engineer.create_site_visit",
            key,
            None,
            settings.constants.visit_created,
            visit_result,
            201,
        )
        db.commit()
        return success_response(
            business_code=settings.constants.visit_created, data=visit_result, settings=settings
        )
    except IntegrityError:
        db.rollback()
        return error_response(
            status_code=409, business_code=settings.constants.resource_conflict, settings=settings
        )
    except Exception:
        db.rollback()
        raise


# Tính khoảng cách GPS so với snapshot Site bằng công thức Haversine.
def _distance_meters(lat1: float, lon1: float, lat2: float, lon2: float) -> float:
    earth_radius_m = 6_371_000.0
    lat1_rad = math.radians(lat1)
    lat2_rad = math.radians(lat2)
    d_lat = math.radians(lat2 - lat1)
    d_lon = math.radians(lon2 - lon1)
    value = (
        math.sin(d_lat / 2) ** 2
        + math.cos(lat1_rad) * math.cos(lat2_rad) * math.sin(d_lon / 2) ** 2
    )
    return earth_radius_m * 2 * math.asin(math.sqrt(value))


# Ghi bằng chứng vị trí bất biến và tự công nhận GPS trong giới hạn cấu hình.
@router.post(
    "/site-visits/{siteVisitId}/location-checks", response_model=ApiResponse, status_code=201
)
def create_location_check(
    site_visit_id: Annotated[UUID, Path(alias="siteVisitId")],
    payload: LocationCheckCreate,
    request: Request,
    principal: Annotated[AuthenticatedPrincipal, Depends(get_active_technician)],
    db: Annotated[Session, Depends(get_db)],
    idempotency_key: Annotated[str | None, Header(alias="Idempotency-Key")] = None,
) -> ApiResponse | JSONResponse:
    settings = request.app.state.settings
    key, replay = _begin_command(
        db,
        settings,
        principal.user_id,
        "engineer.create_location_check",
        idempotency_key,
        payload.model_dump(mode="json") | {"siteVisitId": str(site_visit_id)},
    )
    if replay is not None:
        return replay
    try:
        visit = query_one(
            db,
            """SELECT v.id, v.project_id, v.site_id, v.technician_id, v.status, vs.purpose,
                      v.review_status, s.latitude AS target_latitude,
                      s.longitude AS target_longitude
               FROM metalift.site_visits v
               JOIN metalift.visit_schedules vs ON vs.id = v.schedule_id
               JOIN metalift.sites s ON s.id = v.site_id AND s.project_id = v.project_id
               WHERE v.id = :site_visit_id FOR UPDATE OF v""",
            {"site_visit_id": site_visit_id},
        )
        if visit is None or visit["technician_id"] != principal.user_id:
            db.rollback()
            return error_response(status_code=404, settings=settings)
        if _active_assignment(db, visit["project_id"], principal.user_id) is None:
            db.rollback()
            return error_response(
                status_code=403,
                business_code=settings.constants.admin_scope_denied,
                settings=settings,
            )
        if visit["purpose"] == "INITIAL_SURVEY":
            db.rollback()
            return error_response(
                status_code=409,
                business_code=settings.constants.resource_state_conflict,
                message="Lịch khảo sát ban đầu không yêu cầu LocationCheck.",
                settings=settings,
            )
        if visit["status"] not in {"IN_PROGRESS", "PENDING_LOCATION_REVIEW"}:
            db.rollback()
            return error_response(
                status_code=409,
                business_code=settings.constants.resource_state_conflict,
                settings=settings,
            )
        if visit["review_status"] in {"APPROVED", "OVERRIDDEN", "REJECTED", "NOT_REQUIRED"}:
            db.rollback()
            return error_response(
                status_code=409,
                business_code=settings.constants.resource_state_conflict,
                message="LocationCheck đã được quyết định hoặc tự công nhận.",
                settings=settings,
            )
        distance: float | None = None
        if (
            payload.latitude is not None
            and payload.longitude is not None
            and visit["target_latitude"] is not None
            and visit["target_longitude"] is not None
        ):
            distance = _distance_meters(
                payload.latitude,
                payload.longitude,
                float(visit["target_latitude"]),
                float(visit["target_longitude"]),
            )
        accepted = (
            distance is not None
            and distance <= settings.constants.gps_max_distance_meters
            and payload.accuracy_meters is not None
            and payload.accuracy_meters <= settings.constants.gps_max_distance_meters
        )
        gps_status = (
            "WITHIN_RANGE"
            if accepted
            else ("OUT_OF_RANGE" if payload.latitude is not None else "MISSING")
        )
        review_status = "APPROVED" if accepted else "PENDING"
        check = query_one(
            db,
            """INSERT INTO metalift.location_checks
               (site_visit_id, latitude, longitude, captured_at, accuracy_meters,
                gps_unavailable_reason, technician_confirmed_unavailable, distance_meters,
                target_latitude, target_longitude, review_status, reviewed_at)
               VALUES (:site_visit_id, :latitude, :longitude, :captured_at, :accuracy_meters,
                       :unavailable_reason, :technician_confirmed, :distance,
                       :target_latitude, :target_longitude, :review_status,
                       CASE WHEN :accepted THEN clock_timestamp() ELSE NULL END)
               RETURNING id AS "locationCheckId", checked_at AS "checkedAt",
                         captured_at AS "capturedAt", latitude, longitude,
                         accuracy_meters AS "accuracyMeters",
                         technician_confirmed_unavailable AS "technicianConfirmedUnavailable",
                         distance_meters AS "distanceMeters",
                         target_latitude AS "targetLatitude", target_longitude AS "targetLongitude",
                         review_status AS "reviewStatus", reviewed_at AS "reviewedAt" """,
            {
                "site_visit_id": site_visit_id,
                "latitude": payload.latitude,
                "longitude": payload.longitude,
                "captured_at": payload.captured_at,
                "accuracy_meters": payload.accuracy_meters,
                "unavailable_reason": payload.gps_unavailable_reason,
                "technician_confirmed": payload.technician_confirmed_unavailable,
                "distance": distance,
                "target_latitude": visit["target_latitude"],
                "target_longitude": visit["target_longitude"],
                "review_status": review_status,
                "accepted": accepted,
            },
        )
        if check is None:
            raise RuntimeError("Không ghi được LocationCheck.")
        condition = query_one(
            db,
            "SELECT id FROM metalift.site_conditions WHERE site_visit_id = :site_visit_id",
            {"site_visit_id": site_visit_id},
        )
        status = (
            "COMPLETED"
            if accepted and condition is not None
            else ("IN_PROGRESS" if accepted else "PENDING_LOCATION_REVIEW")
        )
        execute_query(
            db,
            """UPDATE metalift.site_visits SET gps_status = :gps_status,
                 distance_meters = :distance, review_status = :review_status,
                 technician_confirmed_at = CASE WHEN :confirmed
                     THEN clock_timestamp() ELSE NULL END,
                 visit_recognized = :accepted, status = :status
               WHERE id = :site_visit_id""",
            {
                "gps_status": gps_status,
                "distance": distance,
                "review_status": review_status,
                "confirmed": payload.technician_confirmed_unavailable,
                "accepted": accepted,
                "status": status,
                "site_visit_id": site_visit_id,
            },
        )
        if key is None:
            raise RuntimeError("Thiếu idempotency key sau validation.")
        result = {
            "locationCheckId": check["locationCheckId"],
            "siteVisitId": site_visit_id,
            "capturedAt": check["capturedAt"],
            "latitude": check["latitude"],
            "longitude": check["longitude"],
            "accuracyMeters": check["accuracyMeters"],
            "targetLatitude": check["targetLatitude"],
            "targetLongitude": check["targetLongitude"],
            "distanceMeters": round(float(check["distanceMeters"]))
            if check["distanceMeters"] is not None
            else None,
            "technicianConfirmedUnavailable": check["technicianConfirmedUnavailable"],
            "reviewStatus": check["reviewStatus"],
            "reviewedAt": check["reviewedAt"],
            "reviewReason": None,
        }
        if review_status == "PENDING":
            execute_query(
                db,
                """INSERT INTO metalift.admin_notifications
                   (recipient_admin_id, kind, message, related_entity_type, related_entity_id)
                   SELECT a.id, 'LOCATION_REVIEW',
                          'Kỹ thuật check-in ngoại lệ vị trí GPS, cần Admin xét duyệt.',
                          'SITE_VISIT', :site_visit_id
                   FROM metalift.user_accounts a
                   WHERE a.role = 'ADMIN' AND a.admin_scope = 'GLOBAL' AND a.is_active""",
                {"site_visit_id": site_visit_id},
            )
        _audit_engineer(
            db,
            principal.user_id,
            "SITE_VISIT_LOCATION_RECORDED",
            "LOCATION_CHECK",
            check["locationCheckId"],
        )
        _command_complete(
            db,
            principal.user_id,
            "engineer.create_location_check",
            key,
            None,
            settings.constants.created,
            result,
            201,
        )
        db.commit()
        return success_response(
            business_code=settings.constants.created, data=result, settings=settings
        )
    except IntegrityError:
        db.rollback()
        return error_response(
            status_code=409, business_code=settings.constants.resource_conflict, settings=settings
        )
    except Exception:
        db.rollback()
        raise


# Ghi phiên bản hiện trạng và hoàn tất SiteVisit khi vị trí đã được chấp nhận.
@router.put(
    "/site-visits/{siteVisitId}/condition",
    response_model=ApiResponse,
    responses={201: {"model": ApiResponse}},
)
def upsert_site_condition(
    site_visit_id: Annotated[UUID, Path(alias="siteVisitId")],
    payload: SiteConditionCreate,
    request: Request,
    principal: Annotated[AuthenticatedPrincipal, Depends(get_active_technician)],
    db: Annotated[Session, Depends(get_db)],
    idempotency_key: Annotated[str | None, Header(alias="Idempotency-Key")] = None,
) -> ApiResponse | JSONResponse:
    settings = request.app.state.settings
    key, replay = _begin_command(
        db,
        settings,
        principal.user_id,
        "engineer.upsert_site_condition",
        idempotency_key,
        payload.model_dump(mode="json") | {"siteVisitId": str(site_visit_id)},
    )
    if replay is not None:
        return replay
    try:
        visit = query_one(
            db,
            """SELECT v.id, v.project_id, v.site_id, v.technician_id, v.status,
                      v.review_status, vs.purpose
               FROM metalift.site_visits v JOIN metalift.visit_schedules vs ON vs.id = v.schedule_id
               WHERE v.id = :site_visit_id FOR UPDATE OF v""",
            {"site_visit_id": site_visit_id},
        )
        if visit is None or visit["technician_id"] != principal.user_id:
            db.rollback()
            return error_response(status_code=404, settings=settings)
        if _active_assignment(db, visit["project_id"], principal.user_id) is None:
            db.rollback()
            return error_response(
                status_code=403,
                business_code=settings.constants.admin_scope_denied,
                settings=settings,
            )
        if visit["status"] not in {"IN_PROGRESS", "PENDING_LOCATION_REVIEW"}:
            db.rollback()
            return error_response(
                status_code=409,
                business_code=settings.constants.resource_state_conflict,
                settings=settings,
            )
        measurements = [item.model_dump(mode="json") for item in payload.measurements]
        current = query_one(
            db,
            """SELECT id FROM metalift.site_conditions
               WHERE site_visit_id = :site_visit_id FOR UPDATE""",
            {"site_visit_id": site_visit_id},
        )
        if current is None:
            condition = query_one(
                db,
                """INSERT INTO metalift.site_conditions
                   (site_visit_id, project_id, site_id, technician_id, measurements,
                    condition_notes)
                   VALUES (:site_visit_id, :project_id, :site_id, :technician_id,
                           CAST(:measurements AS jsonb), :notes)
                   RETURNING id AS "conditionId", recorded_at AS "recordedAt",
                             updated_at AS "updatedAt" """,
                {
                    "site_visit_id": site_visit_id,
                    "project_id": visit["project_id"],
                    "site_id": visit["site_id"],
                    "technician_id": principal.user_id,
                    "measurements": json.dumps(measurements, ensure_ascii=False),
                    "notes": payload.condition_notes,
                },
            )
        else:
            condition = query_one(
                db,
                """UPDATE metalift.site_conditions
                   SET measurements = CAST(:measurements AS jsonb), condition_notes = :notes,
                       updated_at = clock_timestamp()
                   WHERE id = :condition_id
                   RETURNING id AS "conditionId", recorded_at AS "recordedAt",
                             updated_at AS "updatedAt" """,
                {
                    "condition_id": current["id"],
                    "measurements": json.dumps(measurements, ensure_ascii=False),
                    "notes": payload.condition_notes,
                },
            )
        if condition is None:
            raise RuntimeError("Không lưu được hiện trạng.")
        version = query_one(
            db,
            """INSERT INTO metalift.site_condition_versions
               (condition_id, version_number, measurements, condition_notes, actor_id)
               SELECT :condition_id, coalesce(max(version_number), 0) + 1,
                      CAST(:measurements AS jsonb), :notes, :actor_id
               FROM metalift.site_condition_versions WHERE condition_id = :condition_id
               RETURNING version_number""",
            {
                "condition_id": condition["conditionId"],
                "measurements": json.dumps(measurements, ensure_ascii=False),
                "notes": payload.condition_notes,
                "actor_id": principal.user_id,
            },
        )
        accepted = visit["purpose"] == "INITIAL_SURVEY" or visit["review_status"] in {
            "APPROVED",
            "OVERRIDDEN",
        }
        new_status = "COMPLETED" if accepted else "PENDING_LOCATION_REVIEW"
        execute_query(
            db,
            """UPDATE metalift.site_visits SET status = :status,
                 visit_recognized = :recognized WHERE id = :site_visit_id""",
            {"status": new_status, "recognized": accepted, "site_visit_id": site_visit_id},
        )
        if accepted and visit["purpose"] == "INITIAL_SURVEY":
            execute_query(
                db,
                """UPDATE metalift.projects SET stage='CONSTRUCTION_TO_OH'
                   WHERE id=:project AND stage='INITIAL_SURVEY' """,
                {"project": visit["project_id"]},
            )
        result = {
            **condition,
            "siteVisitId": site_visit_id,
            "measurements": measurements,
            "conditionNotes": payload.condition_notes,
            "version": version["version_number"] if version else 1,
        }
        _audit_engineer(
            db,
            principal.user_id,
            "SITE_CONDITION_RECORDED",
            "SITE_CONDITION",
            condition["conditionId"],
        )
        if key is None:
            raise RuntimeError("Thiếu idempotency key sau validation.")
        business_code = (
            settings.constants.construction_condition_created
            if current is None
            else settings.constants.success
        )
        response_status = 201 if current is None else 200
        _command_complete(
            db,
            principal.user_id,
            "engineer.upsert_site_condition",
            key,
            None,
            business_code,
            result,
            response_status,
        )
        db.commit()
        success = success_response(business_code=business_code, data=result, settings=settings)
        return JSONResponse(status_code=201, content=success) if current is None else success
    except IntegrityError:
        db.rollback()
        return error_response(
            status_code=409, business_code=settings.constants.resource_conflict, settings=settings
        )
    except Exception:
        db.rollback()
        raise


# Gửi báo cáo OH bất biến sau SiteVisit hợp lệ và chuyển Project khi mọi Site đạt điều kiện.
@router.post("/site-visits/{siteVisitId}/construction-report", response_model=ApiResponse)
def create_construction_report(
    site_visit_id: Annotated[UUID, Path(alias="siteVisitId")],
    payload: ConstructionReportCreate,
    request: Request,
    principal: Annotated[AuthenticatedPrincipal, Depends(get_active_technician)],
    db: Annotated[Session, Depends(get_db)],
    idempotency_key: Annotated[str | None, Header(alias="Idempotency-Key")] = None,
) -> ApiResponse | JSONResponse:
    settings = request.app.state.settings
    key, replay = _begin_command(
        db,
        settings,
        principal.user_id,
        "engineer.create_construction_report",
        idempotency_key,
        payload.model_dump(mode="json") | {"siteVisitId": str(site_visit_id)},
    )
    if replay is not None:
        return replay
    try:
        visit = query_one(
            db,
            """SELECT v.id, v.project_id, v.site_id, v.technician_id, v.status, vs.purpose
               FROM metalift.site_visits v JOIN metalift.visit_schedules vs ON vs.id = v.schedule_id
               WHERE v.id = :site_visit_id FOR UPDATE OF v""",
            {"site_visit_id": site_visit_id},
        )
        if visit is None or visit["technician_id"] != principal.user_id:
            db.rollback()
            return error_response(status_code=404, settings=settings)
        if _active_assignment(db, visit["project_id"], principal.user_id) is None:
            db.rollback()
            return error_response(status_code=403, settings=settings)
        if visit["status"] != "COMPLETED" or visit["purpose"] != "CONSTRUCTION_CHECK":
            db.rollback()
            return error_response(
                status_code=409,
                business_code=settings.constants.resource_state_conflict,
                settings=settings,
            )
        condition = query_one(
            db,
            "SELECT id FROM metalift.site_conditions WHERE site_visit_id = :visit_id",
            {"visit_id": site_visit_id},
        )
        if condition is None:
            db.rollback()
            return error_response(
                status_code=409,
                business_code=settings.constants.resource_state_conflict,
                settings=settings,
            )
        report = query_one(
            db,
            """INSERT INTO metalift.construction_reports
               (project_id, site_id, site_visit_id, oh_completed_at, report_content, submitted_by)
               VALUES (:project_id, :site_id, :visit_id, :oh_completed_at, :content, :actor_id)
               RETURNING id AS "reportId", project_id AS "projectId", site_id AS "siteId",
                         site_visit_id AS "siteVisitId", oh_completed_at AS "ohCompletedAt",
                         report_content AS "reportContent", submitted_by AS "technicianId",
                         completed_at AS "completedAt" """,
            {
                "project_id": visit["project_id"],
                "site_id": visit["site_id"],
                "visit_id": site_visit_id,
                "oh_completed_at": payload.oh_completed_at,
                "content": payload.report_content,
                "actor_id": principal.user_id,
            },
        )
        if report is None or key is None:
            raise RuntimeError("Không tạo được báo cáo OH.")
        execute_query(
            db,
            """UPDATE metalift.projects p SET stage = 'INSTALLATION'
               WHERE p.id = :project_id AND NOT EXISTS (
                   SELECT 1 FROM metalift.sites s
                   WHERE s.project_id = p.id AND NOT EXISTS (
                       SELECT 1 FROM metalift.construction_reports r WHERE r.site_id = s.id))""",
            {"project_id": visit["project_id"]},
        )
        _audit_engineer(
            db,
            principal.user_id,
            "CONSTRUCTION_REPORT_CREATED",
            "CONSTRUCTION_REPORT",
            report["reportId"],
        )
        _command_complete(
            db,
            principal.user_id,
            "engineer.create_construction_report",
            key,
            None,
            settings.constants.construction_report_created,
            report,
            200,
        )
        db.commit()
        return success_response(
            business_code=settings.constants.construction_report_created,
            data=report,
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


# Lưu lần liên hệ của Kỹ thuật và đóng hỗ trợ bàn giao khi kết nối thành công.
@router.post(
    "/projects/{projectId}/technical-contacts",
    response_model=ApiResponse,
    status_code=201,
)
def create_technical_contact(
    project_id: Annotated[UUID, Path(alias="projectId")],
    payload: TechnicalContactCreate,
    request: Request,
    principal: Annotated[AuthenticatedPrincipal, Depends(get_active_technician)],
    db: Annotated[Session, Depends(get_db)],
    idempotency_key: Annotated[str | None, Header(alias="Idempotency-Key")] = None,
) -> ApiResponse | JSONResponse:
    settings = request.app.state.settings
    if payload.audio_ref is not None and (not payload.via_app or payload.channel != "IN_APP_CALL"):
        return error_response(
            status_code=422,
            business_code=settings.constants.sale_contact_consent_invalid,
            message="audioRef chỉ được dùng cho cuộc gọi trong ứng dụng được phép ghi âm.",
            settings=settings,
        )
    key, replay = _begin_command(
        db,
        settings,
        principal.user_id,
        "engineer.create_technical_contact",
        idempotency_key,
        payload.model_dump(mode="json") | {"projectId": str(project_id)},
    )
    if replay is not None:
        return replay
    try:
        project = query_one(
            db,
            """SELECT p.id AS "projectId", pcl.customer_account_id AS "customerId"
               FROM metalift.projects p
               JOIN metalift.project_customer_links pcl ON pcl.project_id = p.id
               WHERE p.id = :project_id FOR UPDATE OF p""",
            {"project_id": project_id},
        )
        if project is None:
            db.rollback()
            return error_response(status_code=404, settings=settings)
        if _active_assignment(db, project_id, principal.user_id) is None:
            db.rollback()
            return error_response(
                status_code=403,
                business_code=settings.constants.admin_scope_denied,
                settings=settings,
            )
        if payload.audio_ref is not None:
            audio_asset = query_one(
                db,
                """SELECT media_ref FROM metalift.media_assets
                   WHERE media_ref = :media_ref AND parent_type = 'PROJECT'
                     AND parent_id = :project_id AND content_type LIKE 'audio/%'""",
                {"media_ref": payload.audio_ref, "project_id": project_id},
            )
            if audio_asset is None:
                db.rollback()
                return error_response(
                    status_code=422,
                    business_code=settings.constants.sale_contact_consent_invalid,
                    message="audioRef phải là audio media đã cấp cho đúng Project.",
                    settings=settings,
                )
        contact = query_one(
            db,
            """INSERT INTO metalift.technical_contacts
               (project_id, customer_account_id, technician_id, channel, via_app,
                occurred_at, connected, audio_ref)
               VALUES (:project_id, :customer_id, :technician_id, :channel, :via_app,
                       :occurred_at, :connected, :audio_ref)
               RETURNING id AS "contactId", project_id AS "projectId",
                         customer_account_id AS "customerId", technician_id AS "technicianId",
                         channel, via_app AS "viaApp", occurred_at AS "occurredAt",
                         connected, audio_ref AS "audioRef", created_at AS "createdAt" """,
            {
                "project_id": project_id,
                "customer_id": project["customerId"],
                "technician_id": principal.user_id,
                "channel": payload.channel,
                "via_app": payload.via_app,
                "occurred_at": payload.occurred_at,
                "connected": payload.connected,
                "audio_ref": payload.audio_ref,
            },
        )
        if contact is None or key is None:
            raise RuntimeError("Không lưu được TechnicalContact.")
        if payload.connected:
            execute_query(
                db,
                """UPDATE metalift.handover_supports
                   SET status = 'CLOSED', ended_at = clock_timestamp(),
                       ended_by = :technician_id, closing_contact_id = :contact_id
                   WHERE project_id = :project_id AND status = 'OPEN'""",
                {
                    "technician_id": principal.user_id,
                    "contact_id": contact["contactId"],
                    "project_id": project_id,
                },
            )
        _audit_engineer(
            db,
            principal.user_id,
            "TECHNICAL_CONTACT_RECORDED",
            "TECHNICAL_CONTACT",
            contact["contactId"],
        )
        _command_complete(
            db,
            principal.user_id,
            "engineer.create_technical_contact",
            key,
            None,
            settings.constants.contact_created,
            contact,
            201,
        )
        db.commit()
        return success_response(
            business_code=settings.constants.contact_created,
            data=contact,
            settings=settings,
        )
    except IntegrityError:
        db.rollback()
        return error_response(
            status_code=409,
            business_code=settings.constants.resource_conflict,
            settings=settings,
        )
    except Exception:
        db.rollback()
        raise


# Tạo InstallationPlan từ template được Admin vận hành gắn với Project.
@router.put(
    "/projects/{projectId}/installation-plan/agreement",
    response_model=ApiResponse,
    responses={201: {"model": ApiResponse}},
)
def create_installation_agreement(
    project_id: Annotated[UUID, Path(alias="projectId")],
    payload: InstallationAgreement,
    request: Request,
    principal: Annotated[AuthenticatedPrincipal, Depends(get_active_technician)],
    db: Annotated[Session, Depends(get_db)],
    idempotency_key: Annotated[str | None, Header(alias="Idempotency-Key")] = None,
) -> ApiResponse | JSONResponse:
    settings = request.app.state.settings
    key, replay = _begin_command(
        db,
        settings,
        principal.user_id,
        "engineer.create_installation_plan",
        idempotency_key,
        payload.model_dump(mode="json") | {"projectId": str(project_id)},
    )
    if replay is not None:
        return replay
    try:
        assignment = _active_assignment(db, project_id, principal.user_id)
        project = query_one(
            db,
            "SELECT stage FROM metalift.projects WHERE id = :project_id FOR UPDATE",
            {"project_id": project_id},
        )
        if project is None:
            db.rollback()
            return error_response(status_code=404, settings=settings)
        if assignment is None:
            db.rollback()
            return error_response(
                status_code=403,
                business_code=settings.constants.admin_scope_denied,
                settings=settings,
            )
        if project["stage"] != "INSTALLATION":
            workflow_step = query_one(
                db,
                """SELECT max(current_step) AS max_step
                   FROM metalift.site_workflows WHERE project_id = :project_id""",
                {"project_id": project_id},
            )
            if (
                project["stage"] in {"INITIAL_SURVEY", "CONSTRUCTION_TO_OH"}
                and workflow_step is not None
                and int(workflow_step["max_step"] or 0) >= 7
            ):
                execute_query(
                    db,
                    "UPDATE metalift.projects SET stage = 'INSTALLATION' WHERE id = :project_id",
                    {"project_id": project_id},
                )
            else:
                db.rollback()
                return error_response(
                    status_code=409,
                    business_code=settings.constants.resource_state_conflict,
                    settings=settings,
                )
        existing_plan = query_one(
            db,
            """SELECT id AS "installationPlanId", project_id AS "projectId",
                      template_id, completed_at
               FROM metalift.installation_plans
               WHERE project_id = :project_id FOR UPDATE""",
            {"project_id": project_id},
        )
        if existing_plan is not None:
            if existing_plan["completed_at"] is not None:
                db.rollback()
                return error_response(
                    status_code=409,
                    business_code=settings.constants.resource_state_conflict,
                    settings=settings,
                )
            updated_plan = query_one(
                db,
                """UPDATE metalift.installation_plans
                   SET agreed_start = :agreed_start, agreed_days = :agreed_days,
                       updated_at = clock_timestamp()
                   WHERE id = :plan_id
                   RETURNING id AS "installationPlanId", project_id AS "projectId",
                             agreed_start AS "agreedStart", agreed_days AS "agreedDays",
                             completed_at AS "completedAt", updated_at AS "updatedAt" """,
                {
                    "plan_id": existing_plan["installationPlanId"],
                    "agreed_start": payload.agreed_start,
                    "agreed_days": payload.agreed_days,
                },
            )
            if updated_plan is None:
                raise RuntimeError("Không cập nhật được thỏa thuận lắp đặt.")
            counts = query_one(
                db,
                """SELECT count(*) FILTER (WHERE required AND completed_at IS NOT NULL)
                          AS "completedMilestoneCount",
                          count(*) FILTER (WHERE required) AS "requiredMilestoneCount"
                   FROM metalift.installation_milestones WHERE plan_id = :plan_id""",
                {"plan_id": existing_plan["installationPlanId"]},
            )
            if counts is None or key is None:
                raise RuntimeError("Không đọc được tóm tắt checklist lắp đặt.")
            updated_plan.update(counts)
            _audit_engineer(
                db,
                principal.user_id,
                "INSTALLATION_AGREEMENT_UPDATED",
                "INSTALLATION_PLAN",
                existing_plan["installationPlanId"],
            )
            _command_complete(
                db,
                principal.user_id,
                "engineer.create_installation_plan",
                key,
                None,
                settings.constants.success,
                updated_plan,
                200,
            )
            db.commit()
            return success_response(data=updated_plan, settings=settings)
        template = query_one(
            db,
            """SELECT t.id AS template_id, t.version, t.shaft_type
               FROM metalift.project_installation_template_assignments a
               JOIN metalift.installation_checklist_templates t ON t.id = a.template_id
               WHERE a.project_id = :project_id AND t.status = 'ACTIVE' FOR SHARE OF t""",
            {"project_id": project_id},
        )
        if template is None:
            site_wf = query_one(
                db,
                """SELECT elevator_type FROM metalift.site_workflows
                   WHERE project_id = :project_id AND elevator_type IS NOT NULL
                   ORDER BY created_at ASC LIMIT 1""",
                {"project_id": project_id},
            )
            preferred_shaft = site_wf["elevator_type"] if site_wf is not None else None
            if preferred_shaft is not None:
                template = query_one(
                    db,
                    """SELECT id AS template_id, version, shaft_type
                       FROM metalift.installation_checklist_templates
                       WHERE status = 'ACTIVE' AND shaft_type = :shaft_type
                       ORDER BY activated_at DESC NULLS LAST, created_at DESC LIMIT 1 FOR SHARE""",
                    {"shaft_type": preferred_shaft},
                )
            if template is None:
                active_templates = query_many(
                    db,
                    """SELECT id AS template_id, version, shaft_type
                       FROM metalift.installation_checklist_templates
                       WHERE status = 'ACTIVE'
                       ORDER BY activated_at DESC NULLS LAST, created_at DESC LIMIT 2 FOR SHARE""",
                    {},
                )
                if len(active_templates) == 1:
                    template = active_templates[0]
            if template is not None:
                execute_query(
                    db,
                    """INSERT INTO metalift.project_installation_template_assignments
                       (project_id, template_id, assigned_by)
                       VALUES (:project_id, :template_id, :actor_id)
                       ON CONFLICT (project_id) DO NOTHING""",
                    {
                        "project_id": project_id,
                        "template_id": template["template_id"],
                        "actor_id": principal.user_id,
                    },
                )
        if template is None:
            db.rollback()
            return error_response(
                status_code=409,
                business_code=settings.constants.installation_checklist_not_configured,
                message="Chưa có template checklist được cấu hình cho Project.",
                settings=settings,
            )
        template_quality = query_one(
            db,
            """SELECT count(*) AS milestone_count,
                      count(*) FILTER (WHERE m.required AND NOT EXISTS (
                          SELECT 1 FROM metalift.installation_template_items i
                          WHERE i.milestone_template_id = m.id
                      )) AS incomplete_required_milestones
               FROM metalift.installation_template_milestones m
               WHERE m.template_id = :template_id""",
            {"template_id": template["template_id"]},
        )
        if (
            template_quality is None
            or int(template_quality["milestone_count"]) == 0
            or int(template_quality["incomplete_required_milestones"]) > 0
        ):
            db.rollback()
            return error_response(
                status_code=409,
                business_code=settings.constants.installation_checklist_not_configured,
                message="Template checklist chưa có milestone và item hợp lệ.",
                settings=settings,
            )
        plan = query_one(
            db,
            """INSERT INTO metalift.installation_plans
               (project_id, template_id, agreed_start, agreed_days, created_by)
               VALUES (:project_id, :template_id, :agreed_start, :agreed_days, :actor_id)
               RETURNING id AS "installationPlanId", project_id AS "projectId",
                         agreed_start AS "agreedStart", agreed_days AS "agreedDays",
                         created_at AS "createdAt" """,
            {
                "project_id": project_id,
                "template_id": template["template_id"],
                "agreed_start": payload.agreed_start,
                "agreed_days": payload.agreed_days,
                "actor_id": principal.user_id,
            },
        )
        if plan is None:
            raise RuntimeError("Không tạo được InstallationPlan.")
        templates = query_many(
            db,
            """SELECT m.id AS template_milestone_id, m.code, m.name, m.sequence,
                      m.required, m.scope_label
               FROM metalift.installation_template_milestones m
               WHERE m.template_id = :template_id ORDER BY m.sequence, m.id""",
            {"template_id": template["template_id"]},
        )
        for milestone_template in templates:
            milestone = query_one(
                db,
                """INSERT INTO metalift.installation_milestones
                   (plan_id, template_milestone_id, code, name, sequence, required, scope_label)
                   VALUES (:plan_id, :template_id, :code, :name, :sequence, :required, :scope)
                   RETURNING id""",
                {
                    "plan_id": plan["installationPlanId"],
                    "template_id": milestone_template["template_milestone_id"],
                    "code": milestone_template["code"],
                    "name": milestone_template["name"],
                    "sequence": milestone_template["sequence"],
                    "required": milestone_template["required"],
                    "scope": milestone_template["scope_label"],
                },
            )
            if milestone is None:
                raise RuntimeError("Không tạo được InstallationMilestone.")
            items = query_many(
                db,
                """SELECT id, code, description, sequence, required
                   FROM metalift.installation_template_items
                   WHERE milestone_template_id = :milestone_template_id ORDER BY sequence, id""",
                {"milestone_template_id": milestone_template["template_milestone_id"]},
            )
            for item in items:
                execute_query(
                    db,
                    """INSERT INTO metalift.installation_checklist_items
                       (milestone_id, template_item_id, code, description, sequence, required)
                       VALUES (:milestone_id, :template_item_id, :code, :description,
                               :sequence, :required)""",
                    {
                        "milestone_id": milestone["id"],
                        "template_item_id": item["id"],
                        "code": item["code"],
                        "description": item["description"],
                        "sequence": item["sequence"],
                        "required": item["required"],
                    },
                )
        counts = query_one(
            db,
            """SELECT count(*) FILTER (WHERE required AND completed_at IS NOT NULL)
                      AS "completedMilestoneCount",
                      count(*) FILTER (WHERE required) AS "requiredMilestoneCount"
               FROM metalift.installation_milestones WHERE plan_id = :plan_id""",
            {"plan_id": plan["installationPlanId"]},
        )
        if counts is None:
            raise RuntimeError("Không đọc được tóm tắt checklist lắp đặt.")
        result = {**plan, **counts}
        if key is None:
            raise RuntimeError("Thiếu idempotency key sau validation.")
        _audit_engineer(
            db,
            principal.user_id,
            "INSTALLATION_PLAN_CREATED",
            "INSTALLATION_PLAN",
            plan["installationPlanId"],
        )
        _command_complete(
            db,
            principal.user_id,
            "engineer.create_installation_plan",
            key,
            None,
            settings.constants.created,
            result,
            201,
        )
        db.commit()
        return JSONResponse(
            status_code=201,
            content=success_response(
                business_code=settings.constants.created, data=result, settings=settings
            ),
        )
    except IntegrityError:
        db.rollback()
        return error_response(
            status_code=409, business_code=settings.constants.resource_conflict, settings=settings
        )
    except Exception:
        db.rollback()
        raise


# Ghi một dòng nhật ký tiến độ không ghi đè lịch sử trước đó.
@router.post(
    "/installation-plans/{installationPlanId}/progress-updates",
    response_model=ApiResponse,
    status_code=201,
)
def create_installation_progress_update(
    plan_id: Annotated[UUID, Path(alias="installationPlanId")],
    payload: InstallationProgressCreate,
    request: Request,
    principal: Annotated[AuthenticatedPrincipal, Depends(get_active_technician)],
    db: Annotated[Session, Depends(get_db)],
    idempotency_key: Annotated[str | None, Header(alias="Idempotency-Key")] = None,
) -> ApiResponse | JSONResponse:
    settings = request.app.state.settings
    key, replay = _begin_command(
        db,
        settings,
        principal.user_id,
        "engineer.create_installation_progress",
        idempotency_key,
        payload.model_dump(mode="json") | {"installationPlanId": str(plan_id)},
    )
    if replay is not None:
        return replay
    plan = query_one(
        db,
        """SELECT ip.id, ip.project_id, ip.completed_at FROM metalift.installation_plans ip
           WHERE ip.id = :plan_id FOR UPDATE""",
        {"plan_id": plan_id},
    )
    if plan is None:
        db.rollback()
        return error_response(status_code=404, settings=settings)
    if _active_assignment(db, plan["project_id"], principal.user_id) is None:
        db.rollback()
        return error_response(
            status_code=403,
            business_code=settings.constants.admin_scope_denied,
            settings=settings,
        )
    if plan["completed_at"] is not None:
        db.rollback()
        return error_response(
            status_code=409,
            business_code=settings.constants.resource_state_conflict,
            settings=settings,
        )
    update = query_one(
        db,
        """INSERT INTO metalift.installation_progress_updates (plan_id, technician_id, details)
           VALUES (:plan_id, :technician_id, :details)
           RETURNING id AS "progressUpdateId", details, recorded_at AS "recordedAt",
                     technician_id AS "technicianId" """,
        {"plan_id": plan_id, "technician_id": principal.user_id, "details": payload.details},
    )
    if update is None or key is None:
        raise RuntimeError("Không lưu được ProgressUpdate.")
    _audit_engineer(
        db,
        principal.user_id,
        "INSTALLATION_PROGRESS_RECORDED",
        "INSTALLATION_PROGRESS_UPDATE",
        update["progressUpdateId"],
    )
    _command_complete(
        db,
        principal.user_id,
        "engineer.create_installation_progress",
        key,
        None,
        settings.constants.installation_progress_created,
        update,
        201,
    )
    db.commit()
    return success_response(
        business_code=settings.constants.installation_progress_created,
        data=update,
        settings=settings,
    )


# Đánh dấu một checklist item đã hoàn tất trong plan được giao, có thể đính kèm ảnh.
@router.post(
    "/installation-milestones/{milestoneId}/checklist-items/{itemId}/completion",
    response_model=ApiResponse,
)
def complete_installation_checklist_item(
    milestone_id: Annotated[UUID, Path(alias="milestoneId")],
    item_id: Annotated[UUID, Path(alias="itemId")],
    request: Request,
    principal: Annotated[AuthenticatedPrincipal, Depends(get_active_technician)],
    db: Annotated[Session, Depends(get_db)],
    payload: Annotated[ChecklistItemCompletionRequest | None, Body()] = None,
    idempotency_key: Annotated[str | None, Header(alias="Idempotency-Key")] = None,
) -> ApiResponse | JSONResponse:
    settings = request.app.state.settings
    evidence_refs = payload.evidence_refs if payload is not None else []
    key, replay = _begin_command(
        db,
        settings,
        principal.user_id,
        "engineer.complete_installation_item",
        idempotency_key,
        {
            "milestoneId": str(milestone_id),
            "itemId": str(item_id),
            "evidenceRefs": evidence_refs,
        },
    )
    if replay is not None:
        return replay
    try:
        item = query_one(
            db,
            """SELECT ci.id, ci.milestone_id, ci.completed_at, ci.required, ci.applicable,
                      m.plan_id, ip.project_id, ip.completed_at AS plan_completed_at
               FROM metalift.installation_checklist_items ci
               JOIN metalift.installation_milestones m ON m.id = ci.milestone_id
               JOIN metalift.installation_plans ip ON ip.id = m.plan_id
               WHERE ci.id = :item_id AND m.id = :milestone_id FOR UPDATE OF ci, m, ip""",
            {"item_id": item_id, "milestone_id": milestone_id},
        )
        if item is None:
            db.rollback()
            return error_response(status_code=404, settings=settings)
        if _active_assignment(db, item["project_id"], principal.user_id) is None:
            db.rollback()
            return error_response(
                status_code=403,
                business_code=settings.constants.admin_scope_denied,
                settings=settings,
            )
        if item["plan_completed_at"] is not None:
            db.rollback()
            return error_response(
                status_code=409,
                business_code=settings.constants.resource_state_conflict,
                settings=settings,
            )
        if not item["applicable"]:
            db.rollback()
            return error_response(
                status_code=409,
                business_code=settings.constants.resource_state_conflict,
                message="Checklist item không áp dụng cho Project này.",
                settings=settings,
            )
        if evidence_refs:
            found_evidence = query_many(
                db,
                """SELECT swe.media_ref
                   FROM metalift.site_workflow_evidence swe
                   JOIN metalift.sites s ON s.id = swe.site_id
                   WHERE s.project_id = :project_id
                     AND swe.media_ref = ANY(CAST(:refs AS text[]))""",
                {"project_id": item["project_id"], "refs": evidence_refs},
            )
            if len({str(row["media_ref"]) for row in found_evidence}) != len(evidence_refs):
                db.rollback()
                return error_response(
                    status_code=422,
                    business_code=settings.constants.invalid_field,
                    message="Ảnh minh chứng không hợp lệ hoặc không thuộc dự án này.",
                    settings=settings,
                )
        completed = query_one(
            db,
            """UPDATE metalift.installation_checklist_items
               SET completed_at = coalesce(completed_at, clock_timestamp()),
                   completed_by = coalesce(completed_by, :actor_id),
                   evidence_refs = CASE WHEN :has_evidence
                       THEN CAST(:evidence_refs AS jsonb) ELSE evidence_refs END
               WHERE id = :item_id
               RETURNING id AS "itemId", code, description, required,
                         completed_at AS "completedAt",
                         evidence_refs AS "evidenceRefs" """,
            {
                "item_id": item_id,
                "actor_id": principal.user_id,
                "has_evidence": bool(evidence_refs),
                "evidence_refs": json.dumps(evidence_refs, ensure_ascii=False),
            },
        )
        if completed is None or key is None:
            raise RuntimeError("Không hoàn thành được checklist item.")
        _audit_engineer(
            db,
            principal.user_id,
            "INSTALLATION_CHECKLIST_ITEM_COMPLETED",
            "INSTALLATION_CHECKLIST_ITEM",
            completed["itemId"],
        )
        _command_complete(
            db,
            principal.user_id,
            "engineer.complete_installation_item",
            key,
            None,
            settings.constants.installation_checklist_item_completed,
            completed,
            200,
        )
        db.commit()
        return success_response(
            business_code=settings.constants.installation_checklist_item_completed,
            data=completed,
            settings=settings,
        )
    except Exception:
        db.rollback()
        raise


# Chốt milestone chỉ khi tất cả item bắt buộc và áp dụng đã hoàn thành.
@router.post("/installation-milestones/{milestoneId}/completion", response_model=ApiResponse)
def complete_installation_milestone(
    milestone_id: Annotated[UUID, Path(alias="milestoneId")],
    request: Request,
    principal: Annotated[AuthenticatedPrincipal, Depends(get_active_technician)],
    db: Annotated[Session, Depends(get_db)],
    idempotency_key: Annotated[str | None, Header(alias="Idempotency-Key")] = None,
) -> ApiResponse | JSONResponse:
    settings = request.app.state.settings
    key, replay = _begin_command(
        db,
        settings,
        principal.user_id,
        "engineer.complete_installation_milestone",
        idempotency_key,
        {"milestoneId": str(milestone_id)},
    )
    if replay is not None:
        return replay
    try:
        milestone = query_one(
            db,
            """SELECT m.id, m.plan_id, m.template_milestone_id, m.site_id,
                      m.scope_label, m.required, ip.project_id,
                      ip.completed_at AS plan_completed_at, m.completed_at, m.name
               FROM metalift.installation_milestones m
               JOIN metalift.installation_plans ip ON ip.id = m.plan_id
               WHERE m.id = :milestone_id FOR UPDATE OF m, ip""",
            {"milestone_id": milestone_id},
        )
        if milestone is None:
            db.rollback()
            return error_response(status_code=404, settings=settings)
        if _active_assignment(db, milestone["project_id"], principal.user_id) is None:
            db.rollback()
            return error_response(
                status_code=403,
                business_code=settings.constants.admin_scope_denied,
                settings=settings,
            )
        if milestone["plan_completed_at"] is not None:
            db.rollback()
            return error_response(
                status_code=409,
                business_code=settings.constants.resource_state_conflict,
                settings=settings,
            )
        if milestone["template_milestone_id"] is None:
            db.rollback()
            return error_response(
                status_code=409,
                business_code=settings.constants.installation_checklist_not_configured,
                message="Milestone chưa được gắn checklist template hợp lệ.",
                settings=settings,
            )
        incomplete = query_one(
            db,
            """SELECT count(*) AS total FROM metalift.installation_checklist_items
               WHERE milestone_id = :milestone_id AND required AND applicable
                 AND completed_at IS NULL""",
            {"milestone_id": milestone_id},
        )
        if incomplete and int(incomplete["total"]) > 0:
            db.rollback()
            return error_response(
                status_code=409,
                business_code=settings.constants.installation_checklist_items_incomplete,
                message="Còn checklist item bắt buộc chưa hoàn thành.",
                settings=settings,
            )
        completed = query_one(
            db,
            """UPDATE metalift.installation_milestones
               SET completed_at = coalesce(completed_at, clock_timestamp()),
                   completed_by = coalesce(completed_by, :actor_id)
               WHERE id = :milestone_id
               RETURNING id AS "milestoneId", name, completed_at AS "completedAt" """,
            {"milestone_id": milestone_id, "actor_id": principal.user_id},
        )
        if completed is None or key is None:
            raise RuntimeError("Không chốt được milestone.")
        completed["siteId"] = milestone["site_id"]
        completed["scopeLabel"] = milestone["scope_label"]
        completed["required"] = milestone["required"]
        completed["checklistItems"] = query_many(
            db,
            """SELECT id AS "itemId", code, description, required,
                      completed_at AS "completedAt"
               FROM metalift.installation_checklist_items
               WHERE milestone_id = :milestone_id ORDER BY sequence, id""",
            {"milestone_id": milestone_id},
        )
        _audit_engineer(
            db,
            principal.user_id,
            "INSTALLATION_MILESTONE_COMPLETED",
            "INSTALLATION_MILESTONE",
            completed["milestoneId"],
        )
        _command_complete(
            db,
            principal.user_id,
            "engineer.complete_installation_milestone",
            key,
            None,
            settings.constants.installation_milestone_completed,
            completed,
            200,
        )
        db.commit()
        return success_response(
            business_code=settings.constants.installation_milestone_completed,
            data=completed,
            settings=settings,
        )
    except Exception:
        db.rollback()
        raise


# Chốt plan và Project sau khi toàn bộ milestone bắt buộc hoàn thành.
@router.post("/installation-plans/{installationPlanId}/completion", response_model=ApiResponse)
def complete_installation_plan(
    plan_id: Annotated[UUID, Path(alias="installationPlanId")],
    request: Request,
    principal: Annotated[AuthenticatedPrincipal, Depends(get_active_technician)],
    db: Annotated[Session, Depends(get_db)],
    idempotency_key: Annotated[str | None, Header(alias="Idempotency-Key")] = None,
) -> ApiResponse | JSONResponse:
    settings = request.app.state.settings
    key, replay = _begin_command(
        db,
        settings,
        principal.user_id,
        "engineer.complete_installation_plan",
        idempotency_key,
        {"installationPlanId": str(plan_id)},
    )
    if replay is not None:
        return replay
    try:
        plan = query_one(
            db,
            """SELECT id, project_id, completed_at FROM metalift.installation_plans
               WHERE id = :plan_id FOR UPDATE""",
            {"plan_id": plan_id},
        )
        if plan is None:
            db.rollback()
            return error_response(status_code=404, settings=settings)
        if _active_assignment(db, plan["project_id"], principal.user_id) is None:
            db.rollback()
            return error_response(
                status_code=403,
                business_code=settings.constants.admin_scope_denied,
                settings=settings,
            )
        if plan["completed_at"] is not None:
            db.rollback()
            return error_response(
                status_code=409,
                business_code=settings.constants.resource_state_conflict,
                settings=settings,
            )
        incomplete = query_one(
            db,
            """SELECT count(*) AS total FROM metalift.installation_milestones
               WHERE plan_id = :plan_id AND required AND completed_at IS NULL""",
            {"plan_id": plan_id},
        )
        if incomplete and int(incomplete["total"]) > 0:
            db.rollback()
            return error_response(
                status_code=409,
                business_code=settings.constants.installation_milestones_incomplete,
                message="Còn milestone bắt buộc chưa hoàn thành.",
                settings=settings,
            )
        completed = query_one(
            db,
            """UPDATE metalift.installation_plans
               SET actual_end_at = clock_timestamp(), completed_at = clock_timestamp(),
                   completed_by = :completed_by, updated_at = clock_timestamp()
               WHERE id = :plan_id
               RETURNING id AS "installationPlanId", project_id AS "projectId",
                         agreed_start AS "agreedStart", agreed_days AS "agreedDays",
                         completed_at AS "completedAt",
                         (SELECT count(*) FROM metalift.installation_milestones im
                          WHERE im.plan_id = :plan_id AND im.required
                            AND im.completed_at IS NOT NULL) AS "completedMilestoneCount",
                         (SELECT count(*) FROM metalift.installation_milestones im
                          WHERE im.plan_id = :plan_id AND im.required)
                            AS "requiredMilestoneCount" """,
            {"plan_id": plan_id, "completed_by": principal.user_id},
        )
        execute_query(
            db,
            """UPDATE metalift.projects p SET stage = 'COMPLETED'
               WHERE p.id = :project_id AND NOT EXISTS (
                 SELECT 1 FROM metalift.site_workflows sw
                 WHERE sw.project_id = p.id AND sw.service_accepted_at IS NULL
               )""",
            {"project_id": plan["project_id"]},
        )
        if completed is None or key is None:
            raise RuntimeError("Không chốt được InstallationPlan.")
        _audit_engineer(
            db,
            principal.user_id,
            "INSTALLATION_PLAN_COMPLETED",
            "INSTALLATION_PLAN",
            completed["installationPlanId"],
        )
        _command_complete(
            db,
            principal.user_id,
            "engineer.complete_installation_plan",
            key,
            None,
            settings.constants.installation_completed,
            completed,
            200,
        )
        db.commit()
        return success_response(
            business_code=settings.constants.installation_completed,
            data=completed,
            settings=settings,
        )
    except Exception:
        db.rollback()
        raise
