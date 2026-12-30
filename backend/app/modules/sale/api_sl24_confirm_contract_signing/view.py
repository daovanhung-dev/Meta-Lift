from datetime import UTC, datetime, timedelta
from typing import Annotated
from uuid import UUID

from fastapi import Depends, Header, Path, Request
from fastapi.responses import JSONResponse
from sqlalchemy.exc import IntegrityError
from sqlalchemy.orm import Session

from app.core.database import execute_query, get_db, query_many, query_one
from app.core.responses import ApiResponse, error_response, success_response
from app.core.security.authorization import AuthenticatedPrincipal, get_active_sale
from app.modules.admin.shared import _command_complete
from app.modules.commercial import ensure_payment_request
from app.modules.sale.shared import (
    ConfirmSigningRequest,
    _audit_sale,
    _begin_command,
)


# Xác nhận hợp đồng đã ký chỉ khi ảnh được lưu và thuộc đúng SigningRecord.
def confirm_contract_signing(
    record_id: Annotated[UUID, Path(alias="recordId")],
    payload: ConfirmSigningRequest,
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
        "sale.confirm_contract_signing",
        idempotency_key,
        payload.model_dump(mode="json") | {"recordId": str(record_id)},
    )
    if replay is not None:
        return replay
    if not payload.photo_ids:
        db.rollback()
        return error_response(
            status_code=422,
            business_code=settings.constants.sale_signing_photo_required,
            message="Cần ít nhất một ảnh minh chứng đã lưu.",
            settings=settings,
        )
    server_now = datetime.now(UTC)
    if (
        payload.signed_at.tzinfo is None
        or payload.signed_at.utcoffset() is None
        or payload.signed_at > server_now + timedelta(seconds=30)
    ):
        db.rollback()
        return error_response(
            status_code=422,
            business_code=settings.constants.sale_signing_timestamp_invalid,
            message="signedAt cần có UTC offset và không được ở tương lai.",
            settings=settings,
        )
    signed_at = min(payload.signed_at.astimezone(UTC), server_now)
    try:
        signing = query_one(
            db,
            """SELECT sr.id AS record_id, sr.status AS signing_status, sr.contract_id,
                      c.status AS contract_status, c.request_id, c.lead_id, c.sale_id,
                      cr.customer_name, cr.customer_age, cr.national_id,
                      cr.customer_address, cr.service_name, cr.quotation_id,
                      q.total_amount AS quotation_total_amount, l.phone
               FROM metalift.contract_signing_records sr
               JOIN metalift.contracts c ON c.id = sr.contract_id
               JOIN metalift.contract_creation_requests cr ON cr.id = c.request_id
               LEFT JOIN metalift.commercial_quotations q ON q.id = cr.quotation_id
               JOIN metalift.leads l ON l.id = c.lead_id
               WHERE sr.id = :record_id AND c.sale_id = :sale_id
               FOR UPDATE OF sr, c""",
            {"record_id": record_id, "sale_id": principal.user_id},
        )
        if signing is None:
            db.rollback()
            return error_response(status_code=404, settings=settings)
        if (
            signing["signing_status"] != "SCHEDULED"
            or signing["contract_status"] != "PENDING_SIGNATURE"
        ):
            db.rollback()
            return error_response(
                status_code=409,
                business_code=settings.constants.sale_signing_state_conflict,
                settings=settings,
            )
        evidence = query_many(
            db,
            """SELECT id FROM metalift.contract_signing_evidence
               WHERE signing_record_id = :record_id AND id = ANY(CAST(:photo_ids AS UUID[]))""",
            {"record_id": record_id, "photo_ids": payload.photo_ids},
        )
        if len(evidence) != len(payload.photo_ids):
            db.rollback()
            return error_response(
                status_code=409,
                business_code=settings.constants.sale_signing_state_conflict,
                message="Cần ít nhất một ảnh đã lưu thành công và thuộc đúng lịch ký.",
                settings=settings,
            )
        customer = query_one(
            db,
            """INSERT INTO metalift.customers
               (source_lead_id, full_name, phone, age, address, national_id, service_name)
               VALUES (:lead_id, :full_name, :phone, :age, :address, :national_id, :service_name)
               ON CONFLICT (source_lead_id) DO NOTHING
               RETURNING id AS "customerId\"""",
            {
                "lead_id": signing["lead_id"],
                "full_name": signing["customer_name"],
                "phone": signing["phone"],
                "age": signing["customer_age"],
                "address": signing["customer_address"],
                "national_id": signing["national_id"],
                "service_name": signing["service_name"],
            },
        )
        if customer is None:
            customer = query_one(
                db,
                """SELECT id AS "customerId"
                   FROM metalift.customers WHERE source_lead_id = :lead_id FOR UPDATE""",
                {"lead_id": signing["lead_id"]},
            )
        if customer is None:
            raise RuntimeError("Không tạo hoặc đọc được hồ sơ Customer.")
        project = query_one(
            db,
            """INSERT INTO metalift.projects
               (sale_id, customer_id, stage, address_status, owner_full_name,
                owner_phone, owner_address,
                owner_age, owner_national_id, owner_service_name)
               VALUES (:sale_id, :customer_id, 'HANDOVER', 'PENDING', :owner_full_name,
                       :owner_phone,
                       :owner_address, :owner_age, :owner_national_id, :owner_service_name)
               RETURNING id AS "projectId", stage, created_at AS "createdAt\"""",
            {
                "sale_id": principal.user_id,
                "customer_id": customer["customerId"],
                "owner_full_name": signing["customer_name"],
                "owner_phone": signing["phone"],
                "owner_address": signing["customer_address"],
                "owner_age": signing["customer_age"],
                "owner_national_id": signing["national_id"],
                "owner_service_name": signing["service_name"],
            },
        )
        if project is None:
            raise RuntimeError("Không tạo được Project sau khi xác nhận ký.")
        execute_query(
            db,
            """UPDATE metalift.contract_signing_records
               SET status = 'CONFIRMED', signed_at = :signed_at,
                   confirmed_at = clock_timestamp(), confirmed_by = :actor_id,
                   updated_at = clock_timestamp() WHERE id = :record_id""",
            {"signed_at": signed_at, "actor_id": principal.user_id, "record_id": record_id},
        )
        execute_query(
            db,
            """UPDATE metalift.contracts
               SET status = 'SIGNED', customer_id = :customer_id, project_id = :project_id,
                   commercial_quote_id = :quotation_id,
                   total_amount = COALESCE(:total_amount,total_amount),
                   updated_at = clock_timestamp() WHERE id = :contract_id""",
            {
                "customer_id": customer["customerId"],
                "project_id": project["projectId"],
                "contract_id": signing["contract_id"],
                "quotation_id": signing["quotation_id"],
                "total_amount": signing["quotation_total_amount"],
            },
        )
        payment_request = ensure_payment_request(
            db,
            signing["contract_id"],
            "DEPOSIT",
            actor_id=principal.user_id,
        )
        execute_query(
            db,
            """UPDATE metalift.leads
               SET care_status = 'SIGNED', updated_at = clock_timestamp()
               WHERE id = :lead_id""",
            {"lead_id": signing["lead_id"]},
        )
        execute_query(
            db,
            """INSERT INTO metalift.contract_status_history
               (contract_id, previous_status, new_status, actor_id, reason)
               VALUES (:contract_id, 'PENDING_SIGNATURE', 'SIGNED', :actor_id,
                       'Sale confirmed signed contract with stored evidence')""",
            {"contract_id": signing["contract_id"], "actor_id": principal.user_id},
        )
        _audit_sale(db, principal.user_id, "CONTRACT_SIGNED", "CONTRACT", signing["contract_id"])
        confirmed = query_one(
            db,
            """SELECT confirmed_at AS \"confirmedAt\"
               FROM metalift.contract_signing_records WHERE id = :record_id""",
            {"record_id": record_id},
        )
        photos = query_many(
            db,
            """SELECT id AS \"photoId\", signing_record_id AS \"recordId\",
               media_ref AS \"mediaRef\", content_type AS \"contentType\",
               size_bytes AS \"sizeBytes\", captured_at AS \"capturedAt\",
               uploaded_at AS \"uploadedAt\"
               FROM metalift.contract_signing_evidence
               WHERE signing_record_id = :record_id ORDER BY uploaded_at, id""",
            {"record_id": record_id},
        )
        result = {
            "signingRecord": {
                "recordId": record_id,
                "requestId": signing["request_id"],
                "leadId": signing["lead_id"],
                "saleId": signing["sale_id"],
                "signedAt": signed_at,
                "confirmedAt": confirmed["confirmedAt"] if confirmed else None,
                "status": "CONFIRMED",
                "photos": photos,
            },
            "projectId": project["projectId"],
            "paymentRequest": payment_request,
        }
        if key is None:
            raise RuntimeError("Thiếu idempotency key sau validation.")
        _command_complete(
            db,
            principal.user_id,
            "sale.confirm_contract_signing",
            key,
            None,
            settings.constants.sale_signing_confirmed,
            result,
            200,
        )
        db.commit()
        return success_response(
            business_code=settings.constants.sale_signing_confirmed, data=result, settings=settings
        )
    except IntegrityError:
        db.rollback()
        return error_response(
            status_code=409, business_code=settings.constants.resource_conflict, settings=settings
        )
    except Exception:
        db.rollback()
        raise
