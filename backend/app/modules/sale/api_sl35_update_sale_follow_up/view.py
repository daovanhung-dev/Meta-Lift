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
from app.modules.sale.follow_ups import UpdateFollowUpRequest
from app.modules.sale.shared import _audit_sale, _begin_command
from app.utils.authorization import AuthenticatedPrincipal, get_active_sale


# Cập nhật trạng thái hoàn thành hoặc hủy cho một lịch chăm sóc lại của Sale.
def update_sale_follow_up(
    follow_up_id: Annotated[UUID, Path(alias="followUpId")],
    payload: UpdateFollowUpRequest,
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
        "sale.update_lead_follow_up",
        idempotency_key,
        payload.model_dump(mode="json") | {"followUpId": str(follow_up_id)},
    )
    if replay is not None:
        return replay
    try:
        current = query_one(
            db,
            sql_queries.SQL_UPDATE_SALE_FOLLOW_UP_1,
            {"follow_up_id": follow_up_id, "sale_id": principal.user_id},
        )
        if current is None:
            db.rollback()
            return error_response(
                status_code=404,
                business_code=settings.constants.resource_not_found,
                message="Không tìm thấy lịch chăm sóc lại.",
                settings=settings,
            )
        if current["status"] != "SCHEDULED":
            db.rollback()
            return error_response(
                status_code=409,
                business_code=settings.constants.resource_state_conflict,
                message="Lịch chăm sóc lại đã kết thúc hoặc bị hủy.",
                settings=settings,
            )
        if payload.related_communication_id is not None:
            communication = query_one(
                db,
                sql_queries.SQL_UPDATE_SALE_FOLLOW_UP_2,
                {
                    "comm_id": payload.related_communication_id,
                    "lead_id": current["lead_id"],
                    "sale_id": principal.user_id,
                },
            )
            if communication is None:
                db.rollback()
                return error_response(
                    status_code=422,
                    business_code=settings.constants.invalid_field,
                    message="Hội thoại liên kết không thuộc Lead này.",
                    settings=settings,
                )
        updated = query_one(
            db,
            sql_queries.SQL_UPDATE_SALE_FOLLOW_UP_3,
            {
                "status": payload.status,
                "comm_id": payload.related_communication_id,
                "follow_up_id": follow_up_id,
            },
        )
        if updated is None or key is None:
            raise RuntimeError("Không cập nhật được lịch chăm sóc lại.")
        execute_query(
            db,
            sql_queries.SQL_UPDATE_SALE_FOLLOW_UP_4,
            {
                "follow_up_id": follow_up_id,
                "actor_id": principal.user_id,
                "prev_status": current["status"],
                "new_status": payload.status,
                "reason": payload.reason,
            },
        )
        _audit_sale(
            db,
            principal.user_id,
            f"LEAD_FOLLOW_UP_{payload.status}",
            "LEAD_FOLLOW_UP",
            follow_up_id,
        )
        _command_complete(
            db,
            principal.user_id,
            "sale.update_lead_follow_up",
            key,
            None,
            settings.constants.success,
            updated,
            200,
        )
        db.commit()
        return success_response(data=updated, settings=settings)
    except Exception:
        db.rollback()
        raise
