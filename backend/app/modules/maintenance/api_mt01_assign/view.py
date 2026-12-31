"""Điều phối API bảo trì."""

from uuid import UUID

from fastapi import HTTPException, Request

from app.core.database import execute_query, query_one
from app.core.responses import ApiResponse, success_response
from app.modules.guest.shared import audit_guest_action
from app.modules.maintenance.api_mt01_assign import query
from app.modules.maintenance.models import Plan
from app.modules.maintenance.reminders import supersede_service_reminders
from app.modules.maintenance.service import DB, Principal, schedule


# Phân công sau khi bảo trì tiếp nhận, khóa site để tránh sinh lịch trùng.
def assign(site: UUID, body: Plan, request: Request, db: DB, principal: Principal) -> ApiResponse:
    settings = request.app.state.settings
    can_assign = principal.role == "ADMIN" and principal.admin_scope == "GLOBAL"
    can_assign = (
        can_assign
        or query_one(
            db,
            query.SQL_01,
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
        query.SQL_02,
        args,
    )
    if not project or not project["accepted_at"]:
        raise HTTPException(
            409,
            "Cần công trình đã bàn giao, Bảo trì tiếp nhận, có tọa độ và kỹ thuật được phân quyền.",
        )
    old = query_one(
        db,
        query.SQL_03,
        args,
    )
    if old and query_one(db, query.SQL_04, old):
        raise HTTPException(409, "Đã có lượt check-in.")
    execute_query(
        db,
        query.SQL_05,
        args,
    )
    if old:
        identifier = old["id"]
        if old["technician_id"] != body.technicianId:
            supersede_service_reminders(db, identifier)
            execute_query(
                db,
                query.SQL_06,
                args | old,
            )
            execute_query(
                db,
                query.SQL_07,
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
