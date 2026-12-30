import calendar
import json
from datetime import UTC, date, datetime, timedelta
from io import BytesIO
from typing import Annotated, Any
from uuid import UUID
from zoneinfo import ZoneInfo

from fastapi import APIRouter, Depends, Form, HTTPException, Request, UploadFile
from PIL import Image
from pydantic import BaseModel, ConfigDict, Field, field_validator, model_validator
from sqlalchemy.orm import Session

from app.core.config import Settings
from app.core.database import execute_query, get_db, query_many, query_one
from app.core.responses import ApiResponse, success_response
from app.core.security.authorization import (
    AuthenticatedPrincipal,
    get_active_customer,
    get_active_media_user,
    get_active_technician,
)
from app.modules.admin.shared import get_global_admin
from app.modules.engineer.router import _distance_meters
from app.modules.guest.shared import audit_guest_action
from app.modules.maintenance.reminders import enqueue_service_reminders, supersede_service_reminders

router = APIRouter(tags=["maintenance"])
DB = Annotated[Session, Depends(get_db)]
Admin = Annotated[AuthenticatedPrincipal, Depends(get_global_admin)]
Tech = Annotated[AuthenticatedPrincipal, Depends(get_active_technician)]
Guest = Annotated[AuthenticatedPrincipal, Depends(get_active_customer)]
Principal = Annotated[AuthenticatedPrincipal, Depends(get_active_media_user)]


# Giữ chu kỳ bảo trì cố định hai tháng theo QT-KT-01.
class Plan(BaseModel):
    model_config = ConfigDict(extra="forbid")
    technicianId: UUID


# Ghi một hạng mục trong mẫu BM-11 đã được TP Kỹ thuật duyệt.
class MaintenanceChecklistItem(BaseModel):
    model_config = ConfigDict(extra="forbid", str_strip_whitespace=True)

    item: str = Field(min_length=1, max_length=500)
    completed: bool
    notes: str = Field(default="", max_length=2000)


# Ghi kết quả BM-11, chữ ký hai bên và đủ năm ảnh hiện trạng.
class Result(BaseModel):
    model_config = ConfigDict(extra="forbid", str_strip_whitespace=True)
    notes: str = Field(min_length=1, max_length=4000)
    templateId: UUID
    performedAt: datetime | None = None
    checklist: list[MaintenanceChecklistItem] = Field(min_length=1, max_length=10)
    homeownerName: str = Field(min_length=1, max_length=255)
    homeownerSignatureRef: str = Field(min_length=1, max_length=512)
    technicianSignatureRef: str = Field(min_length=1, max_length=512)
    photos: dict[str, str]
    nextScheduledAt: date | None = None
    nextScheduleReason: str | None = Field(default=None, max_length=4000)

    # Kiểm tra ngày có múi giờ (nếu truyền), checklist không trùng và ảnh đủ năm vị trí.
    @model_validator(mode="after")
    def validate_result(self) -> "Result":
        if self.performedAt is not None and (
            self.performedAt.tzinfo is None or self.performedAt.utcoffset() is None
        ):
            raise ValueError("performedAt phải có múi giờ.")
        if len({item.item.casefold() for item in self.checklist}) != len(self.checklist):
            raise ValueError("BM-11 không được có hạng mục trùng.")
        required_photos = {"machineRoom", "carTop", "pit", "doors", "cabin"}
        if set(self.photos) != required_photos or any(
            not self.photos[name].strip() for name in required_photos
        ):
            raise ValueError("BM-11 cần ảnh phòng máy, nóc thang, pit, cửa và cabin.")
        if self.nextScheduleReason is not None and not self.nextScheduleReason.strip():
            raise ValueError("Lý do đổi lịch lần sau không được để trống.")
        return self


# Kiểm tra mức hài lòng và chuẩn hóa nhận xét khi khách đánh giá bảo trì.
class ServiceFeedbackRequest(BaseModel):
    model_config = ConfigDict(extra="forbid", populate_by_name=True)

    rating: int = Field(ge=1, le=5)
    comment: str | None = Field(default=None, max_length=2000)

    # Cắt khoảng trắng dư và chuyển nhận xét rỗng thành null.
    @field_validator("comment")
    @classmethod
    def normalize_comment(cls, value: str | None) -> str | None:
        if value is None:
            return None
        cleaned = value.strip()
        if len(cleaned) > 2000:
            raise ValueError("comment không được vượt quá 2.000 ký tự.")
        return cleaned or None


# Cập nhật lịch hẹn kèm lý do và giữ lịch sử thay đổi.
class Reschedule(BaseModel):
    model_config = ConfigDict(extra="forbid", str_strip_whitespace=True)

    scheduledAt: date
    reason: str = Field(min_length=10, max_length=4000)


# Cộng tháng theo lịch và giới hạn ngày cuối tháng đích.
def _add_calendar_months(value: date, months: int) -> date:
    month_index = value.year * 12 + value.month - 1 + months
    year, month_offset = divmod(month_index, 12)
    month = month_offset + 1
    day = min(value.day, calendar.monthrange(year, month)[1])
    return date(year, month, day)


# Sinh lịch từ ngày thực hiện gần nhất theo số tháng lịch.
def schedule(
    db: Session,
    settings: Settings,
    site: UUID,
    start: datetime,
    *,
    scheduled_at: date | None = None,
) -> UUID:
    plan = query_one(
        db,
        """SELECT p.id AS project,p.customer_id,sp.technician_id,sp.admin_id,
        sp.interval_months FROM metalift.service_plans sp JOIN metalift.sites s ON s.id=sp.site_id
        JOIN metalift.projects p ON p.id=s.project_id WHERE s.id=:site""",
        {"site": site},
    )
    if plan is None:
        raise HTTPException(409, "Cần phân công đội bảo trì trước khi tạo lịch.")
    start_date = start.astimezone(ZoneInfo(settings.constants.business_timezone)).date()
    service_date = scheduled_at or _add_calendar_months(start_date, int(plan["interval_months"]))
    row = query_one(
        db,
        """INSERT INTO metalift.service_schedules
        (project_id,site_id,customer_id,technician_id,service_kind,scheduled_at,created_by)
        VALUES (:project,:site,:customer_id,:technician_id,'MAINTENANCE',:date,:admin_id)
        RETURNING id""",
        plan | {"site": site, "date": service_date},
    )
    if row is None:
        raise HTTPException(409, "Không tạo được lịch bảo trì.")
    identifier: UUID = row["id"]
    enqueue_service_reminders(
        db,
        identifier,
        plan["technician_id"],
        service_date,
        settings,
        include_service_day=True,
    )
    return identifier


# Phân công sau khi bảo trì tiếp nhận, khóa site để tránh sinh lịch trùng.
@router.post("/admin/sites/{site}/maintenance")
def assign(site: UUID, body: Plan, request: Request, db: DB, principal: Principal) -> ApiResponse:
    settings = request.app.state.settings
    can_assign = principal.role == "ADMIN" and principal.admin_scope == "GLOBAL"
    can_assign = (
        can_assign
        or query_one(
            db,
            """SELECT user_id FROM metalift.staff_responsibilities
           WHERE user_id=:actor AND responsibility='MAINTENANCE' AND revoked_at IS NULL""",
            {"actor": principal.user_id},
        )
        is not None
    )
    if not can_assign:
        raise HTTPException(403, "Cần chức trách Phòng Bảo trì hoặc Admin GLOBAL.")
    args = {
        "site": site,
        "tech": body.technicianId,
        "actor": principal.user_id,
    }
    project = query_one(
        db,
        """SELECT COALESCE(sw.maintenance_accepted_at,sw.service_accepted_at) AS accepted_at
        FROM metalift.sites s
        JOIN metalift.projects p ON p.id=s.project_id
        JOIN metalift.site_workflows sw ON sw.site_id=s.id
        JOIN metalift.user_accounts a ON a.id=:tech AND a.role='TECHNICIAN' AND a.is_active
        JOIN metalift.staff_responsibilities sr ON sr.user_id=a.id
          AND sr.responsibility='MAINTENANCE' AND sr.revoked_at IS NULL
        WHERE s.id=:site AND sw.legacy_review_required=FALSE
        AND sw.service_accepted_at IS NOT NULL AND sw.maintenance_accepted_at IS NOT NULL
        AND s.latitude IS NOT NULL AND s.longitude IS NOT NULL FOR UPDATE OF s,sw""",
        args,
    )
    if not project or not project["accepted_at"]:
        raise HTTPException(
            409,
            "Cần công trình đã bàn giao, Bảo trì tiếp nhận, có tọa độ và kỹ thuật được phân quyền.",
        )
    old = query_one(
        db,
        """SELECT id,technician_id FROM metalift.service_schedules
        WHERE site_id=:site AND service_kind='MAINTENANCE' AND status='SCHEDULED' FOR UPDATE""",
        args,
    )
    if old and query_one(
        db, "SELECT schedule_id FROM metalift.service_checkins WHERE schedule_id=:id", old
    ):
        raise HTTPException(409, "Đã có lượt check-in.")
    execute_query(
        db,
        """INSERT INTO metalift.service_plans
           (site_id,technician_id,admin_id,interval_days,interval_months)
           VALUES (:site,:tech,:actor,60,2) ON CONFLICT(site_id) DO UPDATE SET
           technician_id=:tech,admin_id=:actor,interval_days=60,interval_months=2""",
        args,
    )
    if old:
        identifier = old["id"]
        if old["technician_id"] != body.technicianId:
            supersede_service_reminders(db, identifier)
            execute_query(
                db,
                """UPDATE metalift.service_schedules SET technician_id=:tech,
                updated_at=now() WHERE id=:id""",
                args | old,
            )
            execute_query(
                db,
                """INSERT INTO metalift.service_reminder_outbox
                (schedule_id,recipient_user_id,scheduled_date)
                SELECT :id,:tech,scheduled_date FROM metalift.service_reminder_outbox
                WHERE schedule_id=:id AND recipient_user_id=:technician_id
                AND scheduled_date>=timezone('Asia/Ho_Chi_Minh',now())::date
                ON CONFLICT(schedule_id,recipient_user_id,scheduled_date) DO UPDATE
                SET status='PENDING',sent_at=NULL""",
                args | old,
            )
    else:
        identifier = schedule(db, settings, site, project["accepted_at"])
    audit_guest_action(
        db,
        actor_id=principal.user_id,
        actor_role=principal.role,
        action="MAINTENANCE_ASSIGNED",
        entity_type="SERVICE_SCHEDULE",
        entity_id=identifier,
    )
    db.commit()
    return success_response(data={"serviceScheduleId": identifier}, settings=settings)


# Kiểm tra kỹ thuật, ngày đến hạn và tọa độ gốc theo lịch.
def due(
    db: Session,
    identifier: UUID,
    tech: UUID,
    *,
    today: date | None = None,
) -> dict[str, object]:
    row = query_one(
        db,
        """SELECT ss.site_id,s.latitude,s.longitude FROM metalift.service_schedules ss
        JOIN metalift.sites s ON s.id=ss.site_id JOIN metalift.service_plans sp ON sp.site_id=s.id
        WHERE ss.id=:id AND ss.technician_id=:tech AND ss.status='SCHEDULED'
        AND ss.service_kind='MAINTENANCE'
        AND ss.scheduled_at<=COALESCE(CAST(:today AS DATE),
            timezone('Asia/Ho_Chi_Minh',now())::date)
        FOR UPDATE OF ss""",
        {"id": identifier, "tech": tech, "today": today},
    )
    if not row:
        raise HTTPException(409, "Lịch chưa đến hạn hoặc không được giao cho bạn.")
    return row


# Chấp nhận GPS đúng ngưỡng, giữ ảnh riêng tư để Admin duyệt ngoại lệ.
@router.post("/engineer/service-schedules/{identifier}/checkin")
def checkin(
    identifier: UUID,
    request: Request,
    db: DB,
    tech: Tech,
    latitude: Annotated[float | None, Form(ge=-90, le=90)] = None,
    longitude: Annotated[float | None, Form(ge=-180, le=180)] = None,
    accuracy: Annotated[float | None, Form(ge=0, le=100000)] = None,
    reason: Annotated[str, Form(max_length=1000)] = "",
    photo: UploadFile | None = None,
) -> ApiResponse:
    settings = request.app.state.settings
    row = due(db, identifier, tech.user_id)
    distance = None
    if latitude is not None and longitude is not None and accuracy is not None:
        distance = _distance_meters(
            float(str(row["latitude"])), float(str(row["longitude"])), latitude, longitude
        )
    limit = settings.constants.gps_max_distance_meters
    approved = (
        distance is not None and accuracy is not None and distance <= limit and accuracy <= limit
    )
    image = None
    if not approved:
        if not reason.strip() or not photo:
            raise HTTPException(422, "Cần ảnh tại công trình và lý do để Admin duyệt.")
        image = photo.file.read(settings.constants.media_max_upload_bytes + 1)
        if len(image) > settings.constants.media_max_upload_bytes:
            raise HTTPException(413)
        try:
            with Image.open(BytesIO(image)) as picture:
                if picture.format not in {"JPEG", "PNG", "WEBP"}:
                    raise ValueError
                picture.verify()
        except (OSError, ValueError, Image.DecompressionBombError) as exc:
            raise HTTPException(422, "Ảnh không hợp lệ.") from exc
    status = "APPROVED" if approved else "PENDING"
    inserted = query_one(
        db,
        """INSERT INTO metalift.service_checkins
        (schedule_id,technician_id,latitude,longitude,accuracy,distance,reason,photo,status)
        VALUES (:id,:tech,:lat,:lon,:accuracy,:distance,:reason,:image,:status)
        ON CONFLICT(schedule_id) DO UPDATE SET latitude=:lat,longitude=:lon,accuracy=:accuracy,
        distance=:distance,reason=:reason,photo=:image,status=:status,checked_at=now(),
        reviewed_at=NULL,reviewed_by=NULL WHERE service_checkins.status='REJECTED'
        RETURNING schedule_id""",
        dict(
            id=identifier,
            tech=tech.user_id,
            lat=latitude,
            lon=longitude,
            accuracy=accuracy,
            distance=distance,
            reason=reason,
            image=image,
            status=status,
        ),
    )
    if not inserted:
        raise HTTPException(409)
    audit_guest_action(
        db,
        actor_id=tech.user_id,
        actor_role=tech.role,
        action="SERVICE_CHECKIN",
        entity_type="SERVICE_SCHEDULE",
        entity_id=identifier,
    )
    db.commit()
    return success_response(data={"status": status, "distance": distance}, settings=settings)


# Duyệt ngoại lệ có ảnh và lý do, ghi nhận người quyết định.
@router.post("/admin/maintenance-schedules/{identifier}/review")
def review(identifier: UUID, approved: bool, request: Request, db: DB, admin: Admin) -> ApiResponse:
    status = "APPROVED" if approved else "REJECTED"
    row = query_one(
        db,
        """UPDATE metalift.service_checkins SET status=:status,reviewed_by=:actor,
        reviewed_at=now() WHERE schedule_id=:id AND status='PENDING' AND photo IS NOT NULL
        RETURNING schedule_id""",
        dict(status=status, actor=admin.user_id, id=identifier),
    )
    if not row:
        raise HTTPException(409)
    audit_guest_action(
        db,
        actor_id=admin.user_id,
        actor_role=admin.role,
        action="SERVICE_" + status,
        entity_type="SERVICE_SCHEDULE",
        entity_id=identifier,
    )
    db.commit()
    return success_response(data={"status": status}, settings=request.app.state.settings)


# Ghi lịch đổi hẹn trước khi thực hiện và lập lại các thông báo liên quan.
@router.post("/engineer/service-schedules/{identifier}/reschedule")
def reschedule(
    identifier: UUID,
    body: Reschedule,
    request: Request,
    db: DB,
    tech: Tech,
) -> ApiResponse:
    settings = request.app.state.settings
    service_role = query_one(
        db,
        """SELECT user_id FROM metalift.staff_responsibilities
           WHERE user_id=:actor AND responsibility='MAINTENANCE' AND revoked_at IS NULL""",
        {"actor": tech.user_id},
    )
    if service_role is None:
        raise HTTPException(403, "Cần chức trách Phòng Bảo trì để đổi lịch.")
    today = datetime.now(ZoneInfo(settings.constants.business_timezone)).date()
    if body.scheduledAt <= today:
        raise HTTPException(422, "Ngày hẹn mới phải sau ngày hiện tại.")
    current = query_one(
        db,
        """SELECT site_id,scheduled_at,technician_id FROM metalift.service_schedules
           WHERE id=:id AND technician_id=:actor AND service_kind='MAINTENANCE'
             AND status='SCHEDULED' FOR UPDATE""",
        {"id": identifier, "actor": tech.user_id},
    )
    if current is None:
        raise HTTPException(409, "Lịch không còn hoạt động hoặc không thuộc Kỹ thuật viên.")
    if query_one(
        db,
        "SELECT schedule_id FROM metalift.service_checkins WHERE schedule_id=:id",
        {"id": identifier},
    ):
        raise HTTPException(409, "Không thể đổi lịch sau khi đã check-in.")
    if body.scheduledAt == current["scheduled_at"]:
        raise HTTPException(409, "Ngày hẹn mới trùng lịch hiện tại.")
    execute_query(
        db,
        """INSERT INTO metalift.service_schedule_change_history
           (schedule_id,previous_date,new_date,reason,changed_by)
           VALUES (:id,:previous,:next,:reason,:actor)""",
        {
            "id": identifier,
            "previous": current["scheduled_at"],
            "next": body.scheduledAt,
            "reason": body.reason.strip(),
            "actor": tech.user_id,
        },
    )
    execute_query(
        db,
        """UPDATE metalift.service_schedules SET scheduled_at=:next,updated_at=clock_timestamp()
           WHERE id=:id""",
        {"id": identifier, "next": body.scheduledAt},
    )
    execute_query(
        db,
        """INSERT INTO metalift.service_schedule_events
           (schedule_id,actor_id,previous_status,new_status,reason)
           VALUES (:id,:actor,'SCHEDULED','SCHEDULED',:reason)""",
        {"id": identifier, "actor": tech.user_id, "reason": body.reason.strip()},
    )
    supersede_service_reminders(db, identifier)
    enqueue_service_reminders(
        db,
        identifier,
        tech.user_id,
        body.scheduledAt,
        settings,
        include_service_day=True,
    )
    audit_guest_action(
        db,
        actor_id=tech.user_id,
        actor_role=tech.role,
        action="SERVICE_RESCHEDULED",
        entity_type="SERVICE_SCHEDULE",
        entity_id=identifier,
    )
    db.commit()
    return success_response(
        data={"serviceScheduleId": identifier, "scheduledAt": body.scheduledAt},
        settings=settings,
    )


# Hoàn tất BM-11 sau check-in, lưu chữ ký/ảnh và lập kỳ sau từ ngày thực hiện.
@router.post("/engineer/service-schedules/{identifier}/complete")
def complete(identifier: UUID, body: Result, request: Request, db: DB, tech: Tech) -> ApiResponse:
    settings = request.app.state.settings
    maintenance_role = query_one(
        db,
        """SELECT user_id FROM metalift.staff_responsibilities
           WHERE user_id=:actor AND responsibility='MAINTENANCE' AND revoked_at IS NULL""",
        {"actor": tech.user_id},
    )
    if maintenance_role is None:
        raise HTTPException(403, "Cần chức trách Phòng Bảo trì để hoàn tất BM-11.")
    scheduled = query_one(
        db,
        """SELECT ss.site_id,ss.scheduled_at,ss.status,w.current_step,
                  w.legacy_review_required,w.elevator_type
           FROM metalift.service_schedules ss
           JOIN metalift.site_workflows w ON w.site_id=ss.site_id
           WHERE ss.id=:id AND ss.technician_id=:actor AND ss.service_kind='MAINTENANCE'
           FOR UPDATE OF ss,w""",
        {"id": identifier, "actor": tech.user_id},
    )
    if scheduled is None or scheduled["status"] != "SCHEDULED":
        raise HTTPException(409, "Lịch bảo trì không còn hoạt động hoặc không thuộc bạn.")
    if scheduled["legacy_review_required"] or scheduled["current_step"] != 16:
        raise HTTPException(409, "Cần đối chiếu dự án và hoàn tất bàn giao trước khi bảo trì.")
    checkin_row = query_one(
        db,
        """SELECT status FROM metalift.service_checkins
           WHERE schedule_id=:id AND technician_id=:actor""",
        {"id": identifier, "actor": tech.user_id},
    )
    if checkin_row is None or checkin_row["status"] != "APPROVED":
        raise HTTPException(409, "Cần check-in được chấp nhận trước khi hoàn tất BM-11.")
    tolerance = timedelta(seconds=settings.constants.client_clock_skew_tolerance_seconds)
    server_now = datetime.now(UTC)
    if body.performedAt is not None:
        if body.performedAt > server_now + tolerance:
            raise HTTPException(422, "Ngày thực hiện không thể ở tương lai.")
        performed_at = min(body.performedAt.astimezone(UTC), server_now)
    else:
        performed_at = server_now
    business_date = performed_at.astimezone(ZoneInfo(settings.constants.business_timezone)).date()
    if business_date < scheduled["scheduled_at"]:
        raise HTTPException(422, "Ngày thực hiện không được trước ngày hẹn đã xác nhận.")
    template = query_one(
        db,
        """SELECT items FROM metalift.service_maintenance_templates
           WHERE id=:id AND elevator_type=:type AND status='ACTIVE'""",
        {"id": body.templateId, "type": scheduled["elevator_type"]},
    )
    if template is None:
        raise HTTPException(409, "BM-11 cần mẫu đang hiệu lực đúng loại thang.")
    expected_items = list(template["items"])
    actual_items = [item.item for item in body.checklist]
    if actual_items != expected_items or not all(item.completed for item in body.checklist):
        raise HTTPException(422, "Cần hoàn thành đúng toàn bộ hạng mục trong mẫu BM-11.")
    evidence_refs = [
        body.homeownerSignatureRef,
        body.technicianSignatureRef,
        *body.photos.values(),
    ]
    evidence = query_many(
        db,
        """SELECT media_ref AS "mediaRef",evidence_type AS "evidenceType"
           FROM metalift.site_workflow_evidence
           WHERE site_id=:site AND media_ref=ANY(CAST(:refs AS text[]))""",
        {"site": scheduled["site_id"], "refs": evidence_refs},
    )
    by_ref = {str(item["mediaRef"]): item["evidenceType"] for item in evidence}
    if len(by_ref) != len(set(evidence_refs)):
        raise HTTPException(
            status_code=422, detail="Chữ ký hoặc ảnh chưa được tải lên công trình này."
        )
    if len(set(evidence_refs)) != len(evidence_refs):
        raise HTTPException(422, "Mỗi vị trí ảnh và chữ ký cần một tệp riêng.")
    if any(by_ref[ref] != "SIGNATURE" for ref in evidence_refs[:2]):
        raise HTTPException(status_code=422, detail="Hai chữ ký phải là ảnh ký đã tải lên.")
    if any(by_ref[ref] != "PHOTO" for ref in evidence_refs[2:]):
        raise HTTPException(
            status_code=422, detail="Năm ảnh hiện trạng phải được tải lên đúng loại."
        )
    expected_next = _add_calendar_months(business_date, 2)
    next_date = body.nextScheduledAt or expected_next
    if next_date <= business_date:
        raise HTTPException(
            status_code=422, detail="Ngày bảo trì tiếp theo phải sau ngày thực hiện."
        )
    if next_date != expected_next and not (body.nextScheduleReason or "").strip():
        raise HTTPException(status_code=422, detail="Đổi ngày kỳ sau cần nêu lý do.")
    completed = query_one(
        db,
        """UPDATE metalift.service_schedules SET status='COMPLETED',completed_at=:performed
           WHERE id=:id AND technician_id=:actor AND status='SCHEDULED'
           RETURNING site_id""",
        {"id": identifier, "actor": tech.user_id, "performed": performed_at},
    )
    if completed is None:
        raise HTTPException(409, "Lịch vừa được hoàn tất ở phiên khác.")
    checklist = [item.model_dump(mode="json") for item in body.checklist]
    execute_query(
        db,
        """INSERT INTO metalift.service_records
           (schedule_id,technician_id,performed_at,notes,checklist,evidence_refs,
            completion_status,template_id,homeowner_name,homeowner_signature_ref,
            technician_signature_ref,photos,next_scheduled_at)
           VALUES (:id,:actor,:performed,:notes,CAST(:checklist AS jsonb),CAST(:evidence AS jsonb),
             'COMPLETED',:template,:homeowner,:homeowner_signature,:technician_signature,
             CAST(:photos AS jsonb),:next_date)""",
        {
            "id": identifier,
            "actor": tech.user_id,
            "performed": performed_at,
            "notes": body.notes,
            "checklist": json.dumps(checklist, ensure_ascii=False),
            "evidence": json.dumps(evidence_refs),
            "template": body.templateId,
            "homeowner": body.homeownerName,
            "homeowner_signature": body.homeownerSignatureRef,
            "technician_signature": body.technicianSignatureRef,
            "photos": json.dumps(list(body.photos.values())),
            "next_date": next_date,
        },
    )
    supersede_service_reminders(db, identifier)
    next_id = schedule(
        db,
        settings,
        completed["site_id"],
        performed_at,
        scheduled_at=next_date,
    )
    execute_query(
        db,
        "UPDATE metalift.service_schedules SET next_schedule_id=:next WHERE id=:id",
        {"id": identifier, "next": next_id},
    )
    if next_date != expected_next:
        execute_query(
            db,
            """INSERT INTO metalift.service_schedule_change_history
               (schedule_id,previous_date,new_date,reason,changed_by)
               VALUES (:id,:previous,:next,:reason,:actor)""",
            {
                "id": next_id,
                "previous": expected_next,
                "next": next_date,
                "reason": (body.nextScheduleReason or "").strip(),
                "actor": tech.user_id,
            },
        )
    form_payload: dict[str, Any] = {
        "templateId": str(body.templateId),
        "performedAt": performed_at.isoformat(),
        "checklist": checklist,
        "homeownerName": body.homeownerName,
        "homeownerSignatureRef": body.homeownerSignatureRef,
        "technicianSignatureRef": body.technicianSignatureRef,
        "photos": body.photos,
        "notes": body.notes,
        "nextScheduledAt": next_date.isoformat(),
        "nextScheduleReason": body.nextScheduleReason,
    }
    form_sequence = query_one(
        db,
        """SELECT COALESCE(max(sequence_number),0)+1 AS sequence
           FROM metalift.site_workflow_forms WHERE site_id=:site AND form_code='BM-11'""",
        {"site": completed["site_id"]},
    )
    sequence_number = int(form_sequence["sequence"]) if form_sequence else 1
    if sequence_number > 1000:
        raise HTTPException(409, "Đã đạt giới hạn lưu trữ 1.000 phiếu BM-11 cho công trình.")
    form = query_one(
        db,
        """INSERT INTO metalift.site_workflow_forms
           (site_id,form_code,sequence_number,version,status,payload,submitted_by,submitted_at)
           VALUES (:site,'BM-11',:sequence,1,'SUBMITTED',CAST(:payload AS jsonb),:actor,
                   clock_timestamp())
           RETURNING id""",
        {
            "site": completed["site_id"],
            "sequence": sequence_number,
            "payload": json.dumps(form_payload, ensure_ascii=False),
            "actor": tech.user_id,
        },
    )
    execute_query(
        db,
        """UPDATE metalift.site_workflow_steps SET status='COMPLETED',
           completed_at=COALESCE(completed_at,:performed),completed_by=COALESCE(completed_by,:actor),
           updated_at=clock_timestamp() WHERE site_id=:site AND step_number=16""",
        {
            "site": completed["site_id"],
            "performed": performed_at,
            "actor": tech.user_id,
        },
    )
    execute_query(
        db,
        """INSERT INTO metalift.site_workflow_events
           (site_id,actor_id,event_type,step_number,entity_id,details)
           VALUES (:site,:actor,'STEP_COMPLETED',16,:form,CAST(:details AS jsonb))""",
        {
            "site": completed["site_id"],
            "actor": tech.user_id,
            "form": form["id"] if form else None,
            "details": json.dumps(
                {"serviceScheduleId": str(identifier), "nextScheduleId": str(next_id)}
            ),
        },
    )
    audit_guest_action(
        db,
        actor_id=tech.user_id,
        actor_role=tech.role,
        action="SERVICE_COMPLETED",
        entity_type="SERVICE_SCHEDULE",
        entity_id=identifier,
    )
    db.commit()
    return success_response(
        data={"nextScheduleId": next_id, "nextScheduledAt": next_date},
        settings=settings,
    )


# Cho khách xem lịch và kết quả thuộc dự án được liên kết.
@router.get("/guest/projects/{project}/maintenance")
def history(project: UUID, request: Request, db: DB, guest: Guest) -> ApiResponse:
    rows = query_many(
        db,
        """SELECT ss.id AS "serviceScheduleId",ss.project_id AS "projectId",
        ss.scheduled_at AS "serviceDate",ss.status,a.display_name AS "technicianName",
        ss.completed_at AS "completedAt",s.address,r.notes,
        (SELECT jsonb_build_object(
            'feedbackId',sf.id,'serviceScheduleId',sf.service_schedule_id,
            'rating',sf.rating,'comment',sf.comment,'submittedAt',sf.submitted_at)
         FROM metalift.service_feedback sf
         WHERE sf.service_schedule_id=ss.id AND sf.customer_id=:actor
         ORDER BY sf.submitted_at DESC,sf.id DESC LIMIT 1) AS "myFeedback"
        FROM metalift.service_schedules ss JOIN metalift.sites s ON s.id=ss.site_id
        JOIN metalift.project_customer_links l ON l.project_id=ss.project_id
        LEFT JOIN metalift.user_accounts a ON a.id=ss.technician_id
        LEFT JOIN metalift.service_records r ON r.schedule_id=ss.id
        WHERE ss.project_id=:project AND l.customer_account_id=:actor
        ORDER BY ss.scheduled_at DESC LIMIT 100""",
        {"project": project, "actor": guest.user_id},
    )
    return success_response(data=rows, settings=request.app.state.settings)


# Cho khách xem chi tiết một lượt bảo trì và đánh giá đã gửi nếu có.
@router.get("/guest/projects/{project}/maintenance/{schedule_id}")
def maintenance_detail(
    project: UUID, schedule_id: UUID, request: Request, db: DB, guest: Guest
) -> ApiResponse:
    row = query_one(
        db,
        """SELECT ss.id AS "serviceScheduleId",ss.project_id AS "projectId",
        ss.scheduled_at AS "serviceDate",ss.status,a.display_name AS "technicianName",
        ss.completed_at AS "completedAt",s.address,r.notes,
        (SELECT jsonb_build_object(
            'feedbackId',sf.id,'serviceScheduleId',sf.service_schedule_id,
            'rating',sf.rating,'comment',sf.comment,'submittedAt',sf.submitted_at)
         FROM metalift.service_feedback sf
         WHERE sf.service_schedule_id=ss.id AND sf.customer_id=:actor
         ORDER BY sf.submitted_at DESC,sf.id DESC LIMIT 1) AS "myFeedback"
        FROM metalift.service_schedules ss JOIN metalift.sites s ON s.id=ss.site_id
        JOIN metalift.project_customer_links l ON l.project_id=ss.project_id
        LEFT JOIN metalift.user_accounts a ON a.id=ss.technician_id
        LEFT JOIN metalift.service_records r ON r.schedule_id=ss.id
        WHERE ss.project_id=:project AND ss.id=:schedule_id
          AND l.customer_account_id=:actor""",
        {"project": project, "schedule_id": schedule_id, "actor": guest.user_id},
    )
    if row is None:
        raise HTTPException(404, "Không tìm thấy lượt bảo trì.")
    return success_response(data=row, settings=request.app.state.settings)


# Ghi một đánh giá bất biến của khách hàng cho lượt bảo trì đã hoàn tất.
@router.post("/guest/projects/{project}/maintenance/{schedule_id}/feedback", status_code=201)
def submit_maintenance_feedback(
    project: UUID,
    schedule_id: UUID,
    body: ServiceFeedbackRequest,
    request: Request,
    db: DB,
    guest: Guest,
) -> ApiResponse:
    settings = request.app.state.settings
    row = query_one(
        db,
        """SELECT ss.id,ss.status,ss.technician_id,cu.display_name AS "customerDisplayName"
        FROM metalift.service_schedules ss
        JOIN metalift.project_customer_links l ON l.project_id=ss.project_id
        JOIN metalift.user_accounts cu ON cu.id=l.customer_account_id
        WHERE ss.project_id=:project AND ss.id=:schedule_id
          AND l.customer_account_id=:actor
        FOR UPDATE OF ss""",
        {"project": project, "schedule_id": schedule_id, "actor": guest.user_id},
    )
    if row is None:
        raise HTTPException(404, "Không tìm thấy lượt bảo trì.")
    if row["status"] != "COMPLETED" or row["technician_id"] is None:
        raise HTTPException(409, "Chỉ có thể đánh giá sau khi lượt bảo trì hoàn tất.")
    feedback = query_one(
        db,
        """INSERT INTO metalift.service_feedback
           (service_schedule_id,project_id,technician_id,customer_id,
            customer_display_name,rating,comment)
           VALUES (:schedule_id,:project,:technician_id,:actor,
                   :customer_display_name,:rating,:comment)
           ON CONFLICT (service_schedule_id,customer_id) DO NOTHING
           RETURNING id AS "feedbackId",service_schedule_id AS "serviceScheduleId",
                     project_id AS "projectId",technician_id AS "technicianId",
                     rating,comment,submitted_at AS "submittedAt" """,
        {
            "schedule_id": schedule_id,
            "project": project,
            "technician_id": row["technician_id"],
            "actor": guest.user_id,
            "customer_display_name": row["customerDisplayName"],
            "rating": body.rating,
            "comment": body.comment,
        },
    )
    if feedback is None:
        db.rollback()
        raise HTTPException(409, "Khách hàng đã đánh giá lượt bảo trì này.")
    audit_guest_action(
        db,
        actor_id=guest.user_id,
        actor_role=guest.role,
        action="GUEST_SERVICE_FEEDBACK_SUBMITTED",
        entity_type="SERVICE_FEEDBACK",
        entity_id=feedback["feedbackId"],
    )
    db.commit()
    return success_response(
        business_code=settings.constants.visit_feedback_created,
        data=feedback,
        settings=settings,
    )
