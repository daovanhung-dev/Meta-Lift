from datetime import date, datetime, timedelta
from io import BytesIO
from typing import Annotated, Literal
from uuid import UUID
from zoneinfo import ZoneInfo

from fastapi import APIRouter, Depends, Form, HTTPException, Request, UploadFile
from PIL import Image
from pydantic import BaseModel, ConfigDict, Field
from sqlalchemy.orm import Session

from app.core.config import Settings
from app.core.database import execute_query, get_db, query_many, query_one
from app.core.responses import ApiResponse, success_response
from app.core.security.authorization import (
    AuthenticatedPrincipal,
    get_active_customer,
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


# Ràng buộc chu kỳ bảo trì theo số ngày.
class Plan(BaseModel):
    model_config = ConfigDict(extra="forbid")
    technicianId: UUID
    intervalDays: int = Field(default=60, ge=1, le=88)


# Ghi kết quả sau khi thực hiện đủ các bước bảo trì.
class Result(BaseModel):
    model_config = ConfigDict(extra="forbid", str_strip_whitespace=True)
    notes: str = Field(min_length=1, max_length=4000)
    checklist: set[Literal["door", "drive", "safety", "test"]] = Field(min_length=4)


# Sinh lịch từ ngày hoàn thành và ghi nhắc trong cùng giao dịch.
def schedule(db: Session, settings: Settings, site: UUID, start: datetime) -> UUID:
    plan = query_one(
        db,
        """SELECT p.id AS project,p.customer_id,sp.technician_id,sp.admin_id,
        sp.interval_days FROM metalift.service_plans sp JOIN metalift.sites s ON s.id=sp.site_id
        JOIN metalift.projects p ON p.id=s.project_id WHERE s.id=:site""",
        {"site": site},
    )
    assert plan
    date = start.astimezone(ZoneInfo(settings.constants.business_timezone)).date() + timedelta(
        days=plan["interval_days"]
    )
    row = query_one(
        db,
        """INSERT INTO metalift.service_schedules
        (project_id,site_id,customer_id,technician_id,service_kind,scheduled_at,created_by)
        VALUES (:project,:site,:customer_id,:technician_id,'MAINTENANCE',:date,:admin_id)
        RETURNING id""",
        plan | {"site": site, "date": date},
    )
    assert row
    identifier: UUID = row["id"]
    enqueue_service_reminders(
        db, identifier, plan["technician_id"], date, settings, include_service_day=True
    )
    return identifier


# Phân công sau khi dự án hoàn thiện, khóa công trình để tránh sinh lịch trùng.
@router.post("/admin/sites/{site}/maintenance")
def assign(site: UUID, body: Plan, request: Request, db: DB, admin: Admin) -> ApiResponse:
    settings = request.app.state.settings
    args = {
        "site": site,
        "tech": body.technicianId,
        "days": body.intervalDays,
        "actor": admin.user_id,
    }
    project = query_one(
        db,
        """SELECT p.completed_at FROM metalift.sites s
        JOIN metalift.projects p ON p.id=s.project_id
        JOIN metalift.user_accounts a ON a.id=:tech AND a.role='TECHNICIAN' AND a.is_active
        WHERE s.id=:site AND p.stage='COMPLETED' AND s.latitude IS NOT NULL
        AND s.longitude IS NOT NULL FOR UPDATE OF s""",
        args,
    )
    if not project or not project["completed_at"]:
        raise HTTPException(
            409, "Cần công trình đã hoàn thành, có tọa độ và kỹ thuật đang làm việc."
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
        """INSERT INTO metalift.service_plans(site_id,technician_id,admin_id,interval_days)
        VALUES (:site,:tech,:actor,:days) ON CONFLICT(site_id) DO UPDATE SET
        technician_id=:tech,admin_id=:actor,interval_days=:days""",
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
        identifier = schedule(db, settings, site, project["completed_at"])
    audit_guest_action(
        db,
        actor_id=admin.user_id,
        actor_role=admin.role,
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


# Chỉ hoàn thành sau check-in hợp lệ, tạo lịch kế tiếp đúng một lần.
@router.post("/engineer/service-schedules/{identifier}/complete")
def complete(identifier: UUID, body: Result, request: Request, db: DB, tech: Tech) -> ApiResponse:
    settings = request.app.state.settings
    params = {
        "id": identifier,
        "actor": tech.user_id,
        "notes": body.notes,
        "items": body.model_dump_json(),
    }
    row = query_one(
        db,
        """UPDATE metalift.service_schedules SET status='COMPLETED',completed_at=now()
        WHERE id=:id AND technician_id=:actor AND status='SCHEDULED'
        AND EXISTS(SELECT 1 FROM metalift.service_checkins WHERE schedule_id=:id
            AND technician_id=:actor AND status='APPROVED')
        RETURNING site_id,completed_at""",
        params,
    )
    if not row:
        raise HTTPException(409, "Cần check-in hợp lệ trước khi hoàn tất.")
    execute_query(
        db,
        """INSERT INTO metalift.service_records
        (schedule_id,technician_id,performed_at,notes,checklist,completion_status)
        VALUES (:id,:actor,now(),:notes,CAST(:items AS jsonb)->'checklist','COMPLETED')""",
        params,
    )
    supersede_service_reminders(db, identifier)
    next_id = schedule(db, settings, row["site_id"], row["completed_at"])
    execute_query(
        db,
        "UPDATE metalift.service_schedules SET next_schedule_id=:next WHERE id=:id",
        params | {"next": next_id},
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
    return success_response(data={"nextScheduleId": next_id}, settings=settings)


# Cho khách xem lịch và kết quả thuộc dự án được liên kết.
@router.get("/guest/projects/{project}/maintenance")
def history(project: UUID, request: Request, db: DB, guest: Guest) -> ApiResponse:
    rows = query_many(
        db,
        """SELECT ss.scheduled_at AS "serviceDate",ss.status,a.display_name AS "technicianName",
        ss.completed_at AS "completedAt",s.address,r.notes
        FROM metalift.service_schedules ss JOIN metalift.sites s ON s.id=ss.site_id
        JOIN metalift.project_customer_links l ON l.project_id=ss.project_id
        LEFT JOIN metalift.user_accounts a ON a.id=ss.technician_id
        LEFT JOIN metalift.service_records r ON r.schedule_id=ss.id
        WHERE ss.project_id=:project AND l.customer_account_id=:actor
        ORDER BY ss.scheduled_at DESC LIMIT 100""",
        {"project": project, "actor": guest.user_id},
    )
    return success_response(data=rows, settings=request.app.state.settings)
