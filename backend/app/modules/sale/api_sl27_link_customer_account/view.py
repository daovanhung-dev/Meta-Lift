from typing import Annotated
from uuid import UUID

from fastapi import Depends, Header, Path, Request
from fastapi.responses import JSONResponse
from sqlalchemy.exc import IntegrityError
from sqlalchemy.orm import Session

from app.core.database import execute_query, get_db, query_one
from app.core.responses import ApiResponse, error_response, success_response
from app.modules.admin.shared import _command_complete
from app.modules.guest.shared import enqueue_initial_survey_notifications
from app.modules.sale.api_sl27_link_customer_account import query as api_query
from app.modules.sale.shared import (
    CustomerProjectLinkRequest,
    _audit_sale,
    _begin_command,
)
from app.utils.authorization import AuthenticatedPrincipal, get_active_sale


# Liên kết account CUSTOMER đã xác minh số điện thoại với Project của Sale.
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
        api_query.VIEW_LINK_CUSTOMER_ACCOUNT_1,
        {"project_id": project_id, "sale_id": principal.user_id},
    )
    if project is None:
        db.rollback()
        return error_response(
            status_code=404,
            business_code=settings.constants.resource_not_found,
            settings=settings,
        )
    if project.get("address_status") != "LEGACY":
        db.rollback()
        return error_response(
            status_code=409,
            business_code=settings.constants.resource_state_conflict,
            message="Dự án mới dùng luồng lưu chủ nhà và xác nhận địa chỉ trước khi bàn giao.",
            settings=settings,
        )
    account = query_one(
        db,
        api_query.VIEW_LINK_CUSTOMER_ACCOUNT_2,
        {"account_id": payload.customer_account_id},
    )
    if (
        account is None
        or account["role"] != "CUSTOMER"
        or not account["is_active"]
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
            api_query.VIEW_LINK_CUSTOMER_ACCOUNT_3,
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
        linked["customerDisplayName"] = account["display_name"]
        execute_query(
            db,
            api_query.VIEW_LINK_CUSTOMER_ACCOUNT_4,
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
            settings.constants.sale_project_linked,
            linked,
            201,
        )
        db.commit()
        return success_response(
            business_code=settings.constants.sale_project_linked, data=linked, settings=settings
        )
    except IntegrityError:
        db.rollback()
        return error_response(
            status_code=409, business_code=settings.constants.resource_conflict, settings=settings
        )
    except Exception:
        db.rollback()
        raise
