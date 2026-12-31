from typing import Annotated

from fastapi import Depends, Header, Request
from fastapi.responses import JSONResponse
from sqlalchemy.exc import IntegrityError
from sqlalchemy.orm import Session

from app.core.database import get_db, query_one
from app.core.responses import ApiResponse, error_response, success_response
from app.modules.admin.shared import _command_complete
from app.modules.sale.api_sl18_create_contract_request import query as api_query
from app.modules.sale.shared import (
    CreateContractRequest,
    _audit_sale,
    _begin_command,
)
from app.utils.authorization import AuthenticatedPrincipal, get_active_sale


# Tạo yêu cầu hợp đồng từ Lead đang thuộc quyền Sale.
def create_contract_request(
    payload: CreateContractRequest,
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
        "sale.create_contract_request",
        idempotency_key,
        payload.model_dump(mode="json"),
    )
    if replay is not None:
        return replay
    try:
        lead = query_one(
            db,
            api_query.VIEW_CREATE_CONTRACT_REQUEST_1,
            {"lead_id": payload.lead_id, "sale_id": principal.user_id},
        )
        if lead is None:
            db.rollback()
            return error_response(status_code=404, settings=settings)
        if payload.quotation_id is not None:
            quotation = query_one(
                db,
                api_query.VIEW_CREATE_CONTRACT_REQUEST_2,
                {
                    "id": payload.quotation_id,
                    "lead": payload.lead_id,
                    "sale": principal.user_id,
                },
            )
            if quotation is None:
                db.rollback()
                return error_response(
                    status_code=409,
                    business_code=settings.constants.resource_state_conflict,
                    message=(
                        "Chỉ báo giá đã được khách chấp thuận và còn hạn mới tạo hợp đồng được."
                    ),
                    settings=settings,
                )
        existing = query_one(
            db,
            api_query.VIEW_CREATE_CONTRACT_REQUEST_3,
            {"lead_id": payload.lead_id},
        )
        if existing is not None:
            db.rollback()
            return error_response(
                status_code=409,
                business_code=settings.constants.resource_conflict,
                message="Lead đã có yêu cầu hợp đồng đang được xử lý.",
                settings=settings,
            )
        customer = payload.customer
        created = query_one(
            db,
            api_query.VIEW_CREATE_CONTRACT_REQUEST_4,
            {
                "lead_id": payload.lead_id,
                "sale_id": principal.user_id,
                "quotation_id": payload.quotation_id,
                "customer_name": customer.full_name,
                "customer_age": customer.age,
                "national_id": customer.national_id,
                "customer_address": customer.address,
                "service_name": customer.service_name,
            },
        )
        if created is None or key is None:
            raise RuntimeError("Không tạo được yêu cầu hợp đồng.")
        _audit_sale(
            db,
            principal.user_id,
            "CONTRACT_REQUEST_CREATED",
            "CONTRACT_REQUEST",
            created["requestId"],
        )
        _command_complete(
            db,
            principal.user_id,
            "sale.create_contract_request",
            key,
            None,
            settings.constants.created,
            created,
            201,
        )
        db.commit()
        return success_response(
            business_code=settings.constants.created, data=created, settings=settings
        )
    except IntegrityError:
        db.rollback()
        return error_response(
            status_code=409, business_code=settings.constants.resource_conflict, settings=settings
        )
    except Exception:
        db.rollback()
        raise
