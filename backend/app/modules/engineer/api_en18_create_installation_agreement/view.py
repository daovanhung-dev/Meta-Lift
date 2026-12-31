"""Điều phối API nghiệp vụ kỹ thuật."""

from typing import Annotated
from uuid import UUID

from fastapi import Depends, Header, Path, Request
from fastapi.responses import JSONResponse
from sqlalchemy.exc import IntegrityError
from sqlalchemy.orm import Session

from app.core.database import execute_query, get_db, query_many, query_one
from app.core.responses import ApiResponse, error_response, success_response
from app.modules.admin.shared import (
    _command_complete,
)
from app.modules.engineer.api_en18_create_installation_agreement import query
from app.modules.engineer.models import InstallationAgreement
from app.modules.engineer.shared_commands import _active_assignment, _audit_engineer, _begin_command
from app.utils.authorization import AuthenticatedPrincipal, get_active_technician


# Tạo InstallationPlan từ template được Admin vận hành gắn với Project.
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
            query.SQL_01,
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
                query.SQL_02,
                {"project_id": project_id},
            )
            if (
                project["stage"] in {"INITIAL_SURVEY", "CONSTRUCTION_TO_OH"}
                and workflow_step is not None
                and int(workflow_step["max_step"] or 0) >= 7
            ):
                execute_query(
                    db,
                    query.SQL_03,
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
            query.SQL_04,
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
                query.SQL_05,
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
                query.SQL_06,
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
            query.SQL_07,
            {"project_id": project_id},
        )
        if template is None:
            site_wf = query_one(
                db,
                query.SQL_08,
                {"project_id": project_id},
            )
            preferred_shaft = site_wf["elevator_type"] if site_wf is not None else None
            if preferred_shaft is not None:
                template = query_one(
                    db,
                    query.SQL_09,
                    {"shaft_type": preferred_shaft},
                )
            if template is None:
                active_templates = query_many(
                    db,
                    query.SQL_10,
                    {},
                )
                if len(active_templates) == 1:
                    template = active_templates[0]
            if template is not None:
                execute_query(
                    db,
                    query.SQL_11,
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
            query.SQL_12,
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
            query.SQL_13,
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
            query.SQL_14,
            {"template_id": template["template_id"]},
        )
        for milestone_template in templates:
            milestone = query_one(
                db,
                query.SQL_15,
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
                query.SQL_16,
                {"milestone_template_id": milestone_template["template_milestone_id"]},
            )
            for item in items:
                execute_query(
                    db,
                    query.SQL_17,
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
            query.SQL_18,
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
