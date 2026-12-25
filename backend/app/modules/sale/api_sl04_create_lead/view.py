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
    CreateLeadRequest,
    _audit_sale,
    _begin_command,
)


# Ghi Lead do Sale tiếp nhận sau khi kiểm tra trùng số điện thoại trong scope.
def create_lead(
    payload: CreateLeadRequest,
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
        "sale.create_lead",
        idempotency_key,
        payload.model_dump(mode="json"),
    )
    if replay is not None:
        return replay
    try:
        execute_query(
            db, "SELECT pg_advisory_xact_lock(hashtext(:phone))", {"phone": payload.phone}
        )
        duplicate = query_one(
            db,
            """SELECT id FROM metalift.leads
               WHERE phone = :phone
               LIMIT 1 FOR UPDATE""",
            {"sale_id": principal.user_id, "phone": payload.phone},
        )
        if duplicate is not None:
            db.rollback()
            return error_response(
                status_code=409,
                business_code=settings.constants.resource_conflict,
                message="Hệ thống đã có Lead dùng số điện thoại này.",
                settings=settings,
            )
        lead = query_one(
            db,
            """INSERT INTO metalift.leads
               (sale_id, phone, full_name, age, address, objective, initial_potential)
               VALUES (:sale_id, :phone, :full_name, :age, :address, :objective, :potential)
               RETURNING id AS "leadId", sale_id AS "saleId", phone, full_name AS "fullName",
                         age, address, objective, initial_potential AS "initialPotential",
                         created_at AS "createdAt", updated_at AS "updatedAt\"""",
            {
                "sale_id": principal.user_id,
                "phone": payload.phone,
                "full_name": payload.full_name,
                "age": payload.age,
                "address": payload.address,
                "objective": payload.objective,
                "potential": payload.initial_potential,
            },
        )
        if lead is None or key is None:
            raise RuntimeError("Không tạo được Lead.")
        lead["latestPotential"] = None
        lead["lastActivityAt"] = None
        _audit_sale(db, principal.user_id, "LEAD_CREATED", "LEAD", lead["leadId"])
        _command_complete(
            db,
            principal.user_id,
            "sale.create_lead",
            key,
            None,
            settings.constants.sale_lead_created,
            lead,
            201,
        )
        db.commit()
        return success_response(
            business_code=settings.constants.sale_lead_created, data=lead, settings=settings
        )
    except IntegrityError:
        db.rollback()
        return error_response(
            status_code=409,
            business_code=settings.constants.resource_conflict,
            message="Lead đang có dữ liệu xung đột.",
            settings=settings,
        )
    except Exception:
        db.rollback()
        raise
