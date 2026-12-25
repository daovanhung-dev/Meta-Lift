import json
from typing import Annotated

from fastapi import Depends, Header, Request
from fastapi.responses import JSONResponse
from sqlalchemy.exc import IntegrityError
from sqlalchemy.orm import Session

from app.core.database import execute_query, get_db, query_one
from app.core.responses import ApiResponse, error_response, success_response
from app.core.security.authorization import AuthenticatedPrincipal, get_active_sale
from app.modules.admin.shared import _command_complete
from app.modules.sale.shared import (
    ProjectRequestCreate,
    _audit_sale,
    _begin_command,
    _owner_details,
)


# Gửi yêu cầu bàn giao sau khi Customer account đã được liên kết với Project.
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
            """SELECT p.id, p.customer_id, c.phone, p.owner_address, p.address_status
               FROM metalift.projects p
               JOIN metalift.customers c ON c.id = p.customer_id
               WHERE p.id = :project_id AND p.sale_id = :sale_id FOR UPDATE OF p""",
            {"project_id": payload.project_id, "sale_id": principal.user_id},
        )
        if project is None:
            db.rollback()
            return error_response(status_code=404, settings=settings)
        signed_contract = query_one(
            db,
            """SELECT id FROM metalift.contracts
               WHERE project_id = :project_id AND sale_id = :sale_id AND status = 'SIGNED'
               LIMIT 1""",
            {"project_id": payload.project_id, "sale_id": principal.user_id},
        )
        if signed_contract is None:
            db.rollback()
            return error_response(
                status_code=409,
                business_code=settings.constants.sale_project_handover_precondition_failed,
                message="Project cần có hợp đồng đã ký để gửi yêu cầu bàn giao.",
                settings=settings,
            )
        link = query_one(
            db,
            """SELECT pcl.id AS "linkId", pcl.project_id AS "projectId",
                      pcl.customer_account_id AS "customerAccountId",
                      a.display_name AS "customerDisplayName", pcl.linked_at AS "linkedAt"
               FROM metalift.project_customer_links pcl
               JOIN metalift.user_accounts a ON a.id = pcl.customer_account_id
               WHERE pcl.project_id = :project_id LIMIT 1""",
            {"project_id": payload.project_id},
        )
        if link is None:
            db.rollback()
            return error_response(
                status_code=409,
                business_code=settings.constants.sale_project_handover_precondition_failed,
                message="Cần liên kết tài khoản Customer trước khi bàn giao Project.",
                settings=settings,
            )
        if project["address_status"] != "LEGACY" and (
            project["address_status"] != "CONFIRMED"
            or project["owner_address"] != payload.owner_details.address
        ):
            db.rollback()
            return error_response(
                status_code=409,
                business_code=settings.constants.resource_conflict,
                message="Cần địa chỉ đã được khách xác nhận.",
                settings=settings,
            )
        if payload.owner_details.phone != project["phone"]:
            db.rollback()
            return error_response(
                status_code=409,
                business_code=settings.constants.sale_project_handover_precondition_failed,
                message="Số điện thoại chủ nhà phải khớp hồ sơ Customer đã liên kết.",
                settings=settings,
            )
        created = query_one(
            db,
            """INSERT INTO metalift.project_requests
               (project_id, sale_id, owner_details)
               VALUES (:project_id, :sale_id, CAST(:owner_details AS jsonb))
               RETURNING id AS "requestId", project_id AS "projectId", sale_id AS "saleId",
                         owner_details AS "ownerDetails", status, submitted_at AS "submittedAt\"""",
            {
                "project_id": payload.project_id,
                "sale_id": principal.user_id,
                "owner_details": json.dumps(
                    payload.owner_details.model_dump(mode="json", by_alias=True), ensure_ascii=False
                ),
            },
        )
        if created is None or key is None:
            raise RuntimeError("Không tạo được yêu cầu bàn giao.")
        created["ownerDetails"] = _owner_details(
            payload.owner_details.model_dump(mode="python", by_alias=True)
        )
        created["ownerName"] = payload.owner_details.full_name
        created["address"] = payload.owner_details.address
        created["activeTechnician"] = None
        created["customerProjectLink"] = link
        execute_query(
            db,
            """INSERT INTO metalift.handover_supports
               (project_id, customer_account_id, started_by)
               VALUES (:project_id, :customer_account_id, :started_by)
               ON CONFLICT (project_id) DO NOTHING""",
            {
                "project_id": payload.project_id,
                "customer_account_id": link["customerAccountId"],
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
            settings.constants.sale_project_request_created,
            created,
            201,
        )
        db.commit()
        return success_response(
            business_code=settings.constants.sale_project_request_created,
            data=created,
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
