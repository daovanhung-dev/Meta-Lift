from typing import Annotated
from uuid import UUID

from fastapi import Depends, Header, Path, Request
from fastapi.responses import JSONResponse
from sqlalchemy.exc import IntegrityError
from sqlalchemy.orm import Session

from app.core.database import get_db, query_one
from app.core.responses import ApiResponse, error_response, success_response
from app.modules.admin.shared import _command_complete
from app.modules.sale.api_sl06_update_lead import query as api_query
from app.modules.sale.shared import (
    UpdateLeadRequest,
    _audit_sale,
    _begin_command,
)
from app.utils.authorization import AuthenticatedPrincipal, get_active_sale


# Cập nhật các trường nguồn Lead mà không ghi đè insight do hệ thống tạo.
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
            api_query.VIEW_UPDATE_LEAD_1,
            {"lead_id": lead_id, "sale_id": principal.user_id},
        )
        if lead is None:
            db.rollback()
            return error_response(status_code=404, settings=settings)
        if payload.care_status is not None and lead["care_status"] == "SIGNED":
            db.rollback()
            return error_response(
                status_code=409,
                business_code=settings.constants.resource_state_conflict,
                message="Khách hàng đã ký hợp đồng, không thể đổi trạng thái chăm sóc.",
                settings=settings,
            )
        if payload.phone is not None:
            duplicate = query_one(
                db,
                api_query.VIEW_UPDATE_LEAD_2,
                {
                    "sale_id": principal.user_id,
                    "phone": payload.phone,
                    "lead_id": lead_id,
                },
            )
            if duplicate is not None:
                db.rollback()
                return error_response(
                    status_code=409,
                    business_code=settings.constants.resource_conflict,
                    message="Sale đã có Lead dùng số điện thoại này.",
                    settings=settings,
                )
        values = payload.model_dump(mode="python", by_alias=False, exclude_unset=True)
        fields = {
            "phone": values.get("phone"),
            "full_name": values.get("full_name"),
            "age": values.get("age"),
            "address": values.get("address"),
            "objective": values.get("objective"),
            "initial_potential": values.get("initial_potential"),
            "care_status": values.get("care_status"),
        }
        updated = query_one(
            db,
            api_query.VIEW_UPDATE_LEAD_3,
            {**fields, "lead_id": lead_id, "sale_id": principal.user_id},
        )
        if updated is None or key is None:
            raise RuntimeError("Không cập nhật được Lead.")
        activity = query_one(
            db,
            api_query.VIEW_UPDATE_LEAD_4,
            {"lead_id": lead_id},
        )
        insight = query_one(
            db,
            api_query.VIEW_UPDATE_LEAD_5,
            {"lead_id": lead_id},
        )
        updated["lastActivityAt"] = activity["lastConversationAt"] if activity else None
        updated["latestPotential"] = insight["potential"] if insight else None
        updated["latestInsight"] = insight
        _audit_sale(db, principal.user_id, "LEAD_UPDATED", "LEAD", lead_id)
        _command_complete(
            db,
            principal.user_id,
            "sale.update_lead",
            key,
            None,
            settings.constants.sale_lead_updated,
            updated,
            200,
        )
        db.commit()
        return success_response(
            business_code=settings.constants.sale_lead_updated, data=updated, settings=settings
        )
    except IntegrityError:
        db.rollback()
        return error_response(
            status_code=409, business_code=settings.constants.resource_conflict, settings=settings
        )
    except Exception:
        db.rollback()
        raise
