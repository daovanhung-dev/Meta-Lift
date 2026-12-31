"""Điều phối API Sale."""

from typing import Annotated
from uuid import UUID

from fastapi import Depends, Header, Path, Request
from fastapi.responses import JSONResponse
from sqlalchemy.orm import Session

from app.core.database import execute_query, get_db, query_one
from app.core.responses import ApiResponse, error_response, success_response
from app.modules.admin.shared import _command_complete
from app.modules.sale import follow_ups_query as sql_queries
from app.modules.sale.follow_ups import CreateFollowUpRequest
from app.modules.sale.shared import _audit_sale, _begin_command
from app.utils.authorization import AuthenticatedPrincipal, get_active_sale


# Tạo lịch chăm sóc lại mới để worker tự động nhắc Sale đúng giờ hẹn.
def create_sale_lead_follow_up(
    lead_id: Annotated[UUID, Path(alias="leadId")],
    payload: CreateFollowUpRequest,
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
        "sale.create_lead_follow_up",
        idempotency_key,
        payload.model_dump(mode="json") | {"leadId": str(lead_id)},
    )
    if replay is not None:
        return replay
    try:
        lead = query_one(
            db,
            sql_queries.SQL_CREATE_SALE_LEAD_FOLLOW_UP_1,
            {"lead_id": lead_id, "sale_id": principal.user_id},
        )
        if lead is None:
            db.rollback()
            return error_response(
                status_code=404,
                business_code=settings.constants.resource_not_found,
                message="Không tìm thấy Lead trong phạm vi Sale.",
                settings=settings,
            )
        row = query_one(
            db,
            sql_queries.SQL_CREATE_SALE_LEAD_FOLLOW_UP_2,
            {
                "lead_id": lead_id,
                "sale_id": principal.user_id,
                "scheduled_at": payload.scheduled_at,
                "purpose": payload.purpose,
            },
        )
        if row is None or key is None:
            raise RuntimeError("Không tạo được lịch chăm sóc lại.")
        execute_query(
            db,
            sql_queries.SQL_CREATE_SALE_LEAD_FOLLOW_UP_3,
            {
                "follow_up_id": row["followUpId"],
                "actor_id": principal.user_id,
                "reason": payload.purpose,
            },
        )
        _audit_sale(
            db,
            principal.user_id,
            "LEAD_FOLLOW_UP_CREATED",
            "LEAD_FOLLOW_UP",
            row["followUpId"],
        )
        _command_complete(
            db,
            principal.user_id,
            "sale.create_lead_follow_up",
            key,
            None,
            settings.constants.created,
            row,
            201,
        )
        db.commit()
        return success_response(
            business_code=settings.constants.created, data=row, settings=settings
        )
    except Exception:
        db.rollback()
        raise
