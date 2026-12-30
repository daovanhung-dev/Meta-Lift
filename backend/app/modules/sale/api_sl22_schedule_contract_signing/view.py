from typing import Annotated
from uuid import UUID

from fastapi import Depends, Header, Path, Request
from fastapi.responses import JSONResponse
from sqlalchemy.exc import IntegrityError
from sqlalchemy.orm import Session

from app.core.database import execute_query, get_db, query_one
from app.core.responses import ApiResponse, error_response, success_response
from app.core.security.authorization import AuthenticatedPrincipal, get_active_sale
from app.modules.admin.shared import _command_complete
from app.modules.commercial import _queue_document, _quotation_snapshot
from app.modules.sale.shared import (
    SigningScheduleRequest,
    _audit_sale,
    _begin_command,
)


# Lập lịch ký sau khi Admin đã duyệt và tạo hồ sơ hợp đồng thực tế.
def schedule_contract_signing(
    request_id: Annotated[UUID, Path(alias="requestId")],
    payload: SigningScheduleRequest,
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
        "sale.schedule_contract_signing",
        idempotency_key,
        payload.model_dump(mode="json") | {"requestId": str(request_id)},
    )
    if replay is not None:
        return replay
    try:
        contract_request = query_one(
            db,
            """SELECT id, lead_id, sale_id, quotation_id,status,
                      customer_name,customer_address,service_name
               FROM metalift.contract_creation_requests
               WHERE id = :request_id AND sale_id = :sale_id FOR UPDATE""",
            {"request_id": request_id, "sale_id": principal.user_id},
        )
        if contract_request is None:
            db.rollback()
            return error_response(status_code=404, settings=settings)
        if contract_request["status"] != "APPROVED":
            db.rollback()
            return error_response(
                status_code=409,
                business_code=settings.constants.contract_pending_error,
                message="Chỉ yêu cầu hợp đồng đã duyệt mới được lập lịch ký.",
                settings=settings,
            )
        contract = query_one(
            db,
            """INSERT INTO metalift.contracts
               (request_id,lead_id,sale_id,commercial_quote_id,status)
               VALUES (:request_id,:lead_id,:sale_id,:quotation,'PENDING_SIGNATURE')
               ON CONFLICT (request_id) DO NOTHING
               RETURNING id""",
            {
                "request_id": request_id,
                "lead_id": contract_request["lead_id"],
                "sale_id": principal.user_id,
                "quotation": contract_request["quotation_id"],
            },
        )
        if contract is None:
            db.rollback()
            return error_response(
                status_code=409,
                business_code=settings.constants.resource_conflict,
                message="Hợp đồng đã có lịch ký.",
                settings=settings,
            )
        signing = query_one(
            db,
            """INSERT INTO metalift.contract_signing_records (contract_id, planned_date)
               VALUES (:contract_id, :planned_date)
               RETURNING id AS "recordId", planned_date AS "plannedDate", status""",
            {"contract_id": contract["id"], "planned_date": payload.planned_date},
        )
        execute_query(
            db,
            """INSERT INTO metalift.contract_status_history
               (contract_id, previous_status, new_status, actor_id, reason)
               VALUES (:contract_id, NULL, 'PENDING_SIGNATURE', :actor_id,
                       'Sale scheduled signing')""",
            {"contract_id": contract["id"], "actor_id": principal.user_id},
        )
        if signing is None or key is None:
            raise RuntimeError("Không tạo được lịch ký.")
        quotation_snapshot = (
            _quotation_snapshot(db, contract_request["quotation_id"])
            if contract_request["quotation_id"] is not None
            else {}
        )
        contract_snapshot = {
            **quotation_snapshot,
            "documentNumber": f"HD-{str(contract['id'])[:8].upper()}",
            "customerName": contract_request["customer_name"],
            "customerAddress": contract_request["customer_address"],
            "serviceName": contract_request["service_name"],
            "contractId": str(contract["id"]),
            "draftNotice": "DỰ THẢO HỢP ĐỒNG — KIỂM TRA TRƯỚC KHI KÝ",
        }
        document = _queue_document(
            db,
            document_type="CONTRACT",
            parent_type="CONTRACT",
            parent_id=contract["id"],
            actor_id=principal.user_id,
            snapshot=contract_snapshot,
        )
        result = {
            **signing,
            "requestId": request_id,
            "leadId": contract_request["lead_id"],
            "saleId": principal.user_id,
            "signedAt": None,
            "confirmedAt": None,
            "status": "SCHEDULED",
            "photos": [],
            "contractId": contract["id"],
            "document": document,
        }
        _audit_sale(db, principal.user_id, "CONTRACT_SIGNING_SCHEDULED", "CONTRACT", contract["id"])
        _command_complete(
            db,
            principal.user_id,
            "sale.schedule_contract_signing",
            key,
            None,
            settings.constants.sale_signing_scheduled,
            result,
            200,
        )
        db.commit()
        return success_response(
            business_code=settings.constants.sale_signing_scheduled, data=result, settings=settings
        )
    except IntegrityError:
        db.rollback()
        return error_response(
            status_code=409, business_code=settings.constants.resource_conflict, settings=settings
        )
    except Exception:
        db.rollback()
        raise
