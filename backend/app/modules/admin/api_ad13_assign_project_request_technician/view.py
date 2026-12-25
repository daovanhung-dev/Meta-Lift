"""View điều phối API 13 Admin."""

from typing import Annotated
from uuid import UUID

from fastapi import Depends, Header, Path, Request
from fastapi.responses import JSONResponse
from sqlalchemy.exc import IntegrityError
from sqlalchemy.orm import Session

from app.core.config import Settings
from app.core.database import execute_query, get_db, query_one
from app.core.responses import ApiResponse, error_response, success_response
from app.core.security.authorization import AuthenticatedPrincipal
from app.modules.admin.api_ad13_assign_project_request_technician import query
from app.modules.admin.api_ad13_assign_project_request_technician.models import (
    AssignmentCommand,
)
from app.modules.admin.shared import (
    _assignment_resource,
    _audit,
    _command_complete,
    _command_start,
    _replayed_response,
    _resource_conflict,
    _resource_not_found,
    _validate_idempotency_key,
    get_global_admin,
)


# Gán Technician lần đầu hoặc thay người đang phụ trách và lưu lịch sử.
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
            query.SQL_001,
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
            query.SQL_002,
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
            query.SQL_003,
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
                query.SQL_006,
                {"id": current["id"]},
            )
        if payload.templateId:
            template = query_one(
                db,
                """SELECT id FROM metalift.installation_checklist_templates
                WHERE id=:template AND status='ACTIVE' FOR SHARE""",
                {"template": payload.templateId},
            )
            if not template:
                db.rollback()
                return _resource_not_found(settings)
            execute_query(
                db,
                """INSERT INTO metalift.project_installation_template_assignments
                (project_id,template_id,assigned_by) VALUES (:project,:template,:actor)
                ON CONFLICT (project_id) DO NOTHING""",
                {
                    "project": project_request["project_id"],
                    "template": payload.templateId,
                    "actor": principal.user_id,
                },
            )
        inserted = query_one(
            db,
            query.SQL_004,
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
            """INSERT INTO metalift.engineer_notifications
               (recipient_technician_id, kind, message, reference_type, reference_id)
               VALUES (:technician_id, 'PROJECT_ASSIGNED',
                       'Bạn được phân công vào một dự án mới.', 'PROJECT', :project_id)""",
            {
                "technician_id": payload.technicianId,
                "project_id": project_request["project_id"],
            },
        )
        execute_query(
            db,
            query.SQL_005,
            {"id": request_id},
        )
        execute_query(
            db,
            """UPDATE metalift.projects SET stage = 'INITIAL_SURVEY'
               WHERE id = :project_id AND stage = 'HANDOVER'
                 AND EXISTS (SELECT 1 FROM metalift.sites WHERE project_id = :project_id)""",
            {"project_id": project_request["project_id"]},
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
                query.SQL_007,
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
