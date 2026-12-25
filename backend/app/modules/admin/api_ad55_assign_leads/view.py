from typing import Annotated
from uuid import UUID

from fastapi import Depends, Header, Request
from fastapi.responses import JSONResponse
from sqlalchemy.orm import Session

from app.core.database import get_db
from app.core.responses import ApiResponse, error_response, success_response
from app.core.security.authorization import AuthenticatedPrincipal, get_active_admin
from app.modules.admin import shared
from app.modules.admin.api_ad55_assign_leads import query
from app.modules.admin.api_ad55_assign_leads.models import AssignLeadsRequest
from app.modules.admin.shared import _replayed_response


# Giao toàn bộ Lead chưa phân công cho một Sale trong cùng transaction.
def assign_leads(
    payload: AssignLeadsRequest,
    request: Request,
    principal: Annotated[AuthenticatedPrincipal, Depends(get_active_admin)],
    db: Annotated[Session, Depends(get_db)],
    idempotency_key: Annotated[str | None, Header(alias="Idempotency-Key")] = None,
) -> ApiResponse | JSONResponse:
    settings = request.app.state.settings
    invalid_key = shared._validate_idempotency_key(idempotency_key, settings)
    if invalid_key is not None:
        return invalid_key
    if idempotency_key is None:
        raise RuntimeError("Thiếu khóa sau kiểm tra.")
    sale = query.find_sale(db, payload.sale_id)
    if sale is None or sale.get("is_active") is not True:
        return error_response(
            status_code=404,
            business_code=settings.constants.resource_not_found,
            message="Không tìm thấy Sale đang hoạt động.",
            settings=settings,
        )
    if (
        principal.admin_scope == "SALES_MANAGER"
        and payload.sale_id not in principal.managed_sale_ids
    ):
        return error_response(
            status_code=404,
            business_code=settings.constants.resource_not_found,
            message="Không tìm thấy Sale đang hoạt động.",
            settings=settings,
        )

    started = shared._command_start(
        db,
        principal.user_id,
        "admin.assign_leads",
        idempotency_key,
        payload.model_dump(mode="json", by_alias=True),
        settings,
    )
    if isinstance(started, JSONResponse):
        return started
    if started is not None:
        return _replayed_response(started, settings)
    available = query.find_unassigned_leads(db, payload.lead_ids)
    if len(available) != len(payload.lead_ids):
        db.rollback()
        return error_response(
            status_code=409,
            business_code=settings.constants.resource_conflict,
            message="Có Lead không còn trong hàng chờ chưa phân công.",
            settings=settings,
        )
    assigned = query.assign_leads(db, lead_ids=payload.lead_ids, sale_id=payload.sale_id)
    if len(assigned) != len(payload.lead_ids):
        db.rollback()
        return error_response(
            status_code=409,
            business_code=settings.constants.resource_conflict,
            message="Không thể phân công toàn bộ Lead đã chọn.",
            settings=settings,
        )
    for row in assigned:
        query.insert_assignment_audit(
            db,
            actor_id=principal.user_id,
            actor_role=principal.role,
            lead_id=UUID(str(row["leadId"])),
            sale_id=payload.sale_id,
        )
    data = {
        "saleId": payload.sale_id,
        "saleName": sale["display_name"],
        "assignedCount": len(assigned),
        "leadIds": [row["leadId"] for row in assigned],
    }
    shared._command_complete(
        db,
        principal.user_id,
        "admin.assign_leads",
        idempotency_key,
        started,
        settings.constants.success,
        data,
        200,
    )
    db.commit()
    return success_response(data=data, settings=settings)
