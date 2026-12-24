from typing import Annotated
from uuid import UUID

from fastapi import Depends, Header, Path, Request
from fastapi.responses import JSONResponse
from sqlalchemy.orm import Session

from app.core.database import get_db, query_one
from app.core.responses import ApiResponse, error_response, success_response
from app.core.security.authorization import AuthenticatedPrincipal, get_active_sale
from app.modules.admin.shared import _command_complete
from app.modules.sale.shared import (
    ContractCustomerInput,
    _audit_sale,
    _begin_command,
)


# Bổ sung toàn bộ snapshot khách theo yêu cầu Admin đang ở NEEDS_INFO.
def resubmit_contract_request(
    request_id: Annotated[UUID, Path(alias="requestId")],
    payload: ContractCustomerInput,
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
        "sale.resubmit_contract_request",
        idempotency_key,
        payload.model_dump(mode="json") | {"requestId": str(request_id)},
    )
    if replay is not None:
        return replay
    try:
        contract_request = query_one(
            db,
            """SELECT id, status FROM metalift.contract_creation_requests
               WHERE id = :request_id AND sale_id = :sale_id FOR UPDATE""",
            {"request_id": request_id, "sale_id": principal.user_id},
        )
        if contract_request is None:
            db.rollback()
            return error_response(status_code=404, settings=settings)
        if contract_request["status"] != "NEEDS_INFO":
            db.rollback()
            return error_response(
                status_code=409,
                business_code=settings.constants.contract_pending_error,
                message="Yêu cầu hợp đồng không chờ bổ sung.",
                settings=settings,
            )
        customer = payload
        updated = query_one(
            db,
            """UPDATE metalift.contract_creation_requests
               SET customer_name = :customer_name, customer_age = :customer_age,
                   national_id = :national_id, customer_address = :customer_address,
                   service_name = :service_name, status = 'PENDING', decision = NULL,
                   reason = NULL, decided_by = NULL, decided_at = NULL
               WHERE id = :request_id
               RETURNING id AS "requestId", lead_id AS "leadId",
                         customer_name AS "customerName",
                         '********' || right(national_id, 4) AS "nationalIdMasked",
                         service_name AS "serviceName", status,
                         submitted_at AS "submittedAt", updated_at AS "updatedAt\"""",
            {
                "request_id": request_id,
                "customer_name": customer.full_name,
                "customer_age": customer.age,
                "national_id": customer.national_id,
                "customer_address": customer.address,
                "service_name": customer.service_name,
            },
        )
        if updated is None or key is None:
            raise RuntimeError("Không gửi lại được yêu cầu hợp đồng.")
        _audit_sale(
            db, principal.user_id, "CONTRACT_REQUEST_RESUBMITTED", "CONTRACT_REQUEST", request_id
        )
        _command_complete(
            db,
            principal.user_id,
            "sale.resubmit_contract_request",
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
