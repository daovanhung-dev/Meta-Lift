"""Điều phối API quy trình kỹ thuật."""

import json
from datetime import UTC
from typing import Annotated
from uuid import UUID

from fastapi import Header, HTTPException, Path, Request

from app.core.database import query_one
from app.core.responses import ApiResponse, success_response
from app.modules.qt_kt_workflow.api_wf23_record_payment import query
from app.modules.qt_kt_workflow.models import PaymentReceipt
from app.modules.qt_kt_workflow.shared import DB, Principal, _installment_due, _record_payment_event


# Ghi một lần nhận tiền với khóa chống trùng trước khi Kế toán đối soát.
def record_payment(
    contract_id: Annotated[UUID, Path()],
    payload: PaymentReceipt,
    principal: Principal,
    db: DB,
    request: Request,
    idempotency_key: Annotated[str, Header(alias="Idempotency-Key", min_length=8, max_length=128)],
) -> ApiResponse:
    contract = query_one(
        db,
        query.SELECT_CONTRACTS_01,
        {"id": contract_id},
    )
    if contract is None:
        raise HTTPException(status_code=404, detail="Không tìm thấy hợp đồng.")
    if principal.role != "SALE" or contract["sale_id"] != principal.user_id:
        raise HTTPException(status_code=403, detail="Chỉ Sale phụ trách được ghi nhận khoản thu.")
    if contract["status"] != "SIGNED":
        raise HTTPException(status_code=409, detail="Hợp đồng chưa được ký.")
    previous = query_one(
        db,
        query.SELECT_CONTRACT_PAYMENT_RECEIPTS_02,
        {"key": idempotency_key},
    )
    if previous:
        if (
            previous["contract_id"] != contract_id
            or previous["installment"] != payload.installment
            or previous["amount"] != payload.amount
        ):
            raise HTTPException(status_code=409, detail="Idempotency-Key đã dùng cho khoản khác.")
        db.rollback()
        return success_response(
            data={
                "receiptId": previous["id"],
                "amount": previous["amount"],
                "confirmedAt": previous["confirmed_at"],
                "replayed": True,
            },
            settings=request.app.state.settings,
        )
    if payload.installment != "DEPOSIT" and contract["total_amount"] is None:
        raise HTTPException(
            status_code=409, detail="Cần ghi giá trị hợp đồng trước khi tính các đợt thu."
        )
    due = _installment_due(db, contract_id, payload.installment, int(contract["total_amount"] or 0))
    if payload.amount > due:
        raise HTTPException(
            status_code=422, detail=f"Số tiền vượt khoản còn thiếu của đợt, tối đa {due} VND."
        )
    result = query_one(
        db,
        query.INSERT_CONTRACT_PAYMENT_RECEIPTS_03,
        {
            "key": idempotency_key,
            "contract": contract_id,
            "installment": payload.installment,
            "amount": payload.amount,
            "reference": payload.paymentReference,
            "evidence": json.dumps(payload.evidenceRefs),
            "received": payload.receivedAt.astimezone(UTC),
            "actor": principal.user_id,
        },
    )
    if result is None:
        raise HTTPException(status_code=500, detail="Không lưu được khoản thu.")
    _record_payment_event(
        db,
        contract,
        principal,
        "PAYMENT_RECORDED",
        result["receiptId"],
        payload.installment,
        payload.amount,
    )
    db.commit()
    return success_response(data=result, settings=request.app.state.settings)
