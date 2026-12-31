"""Điều phối API quy trình kỹ thuật."""

from typing import Annotated
from uuid import UUID

from fastapi import HTTPException, Path, Request

from app.core.database import query_many, query_one
from app.core.responses import ApiResponse, success_response
from app.modules.commercial.shared import (
    create_payment_receipt_document,
    settle_payment_requests,
)
from app.modules.qt_kt_workflow.api_wf25_confirm_payment import query
from app.modules.qt_kt_workflow.shared import (
    DB,
    Principal,
    _record_event,
    _require_responsibility,
)


# Xác nhận tiền thực nhận và tính lại điều kiện đặt hàng hoặc bàn giao.
def confirm_payment(
    contract_id: Annotated[UUID, Path()],
    receipt_id: Annotated[UUID, Path()],
    principal: Principal,
    db: DB,
    request: Request,
) -> ApiResponse:
    _require_responsibility(db, principal.user_id, "ACCOUNTING")
    contract = query_one(
        db,
        query.SELECT_CONTRACTS_01,
        {"id": contract_id},
    )
    if contract is None:
        raise HTTPException(status_code=404, detail="Không tìm thấy hợp đồng.")
    receipt = query_one(
        db,
        query.SELECT_CONTRACT_PAYMENT_RECEIPTS_02,
        {"receipt": receipt_id, "contract": contract_id},
    )
    if receipt is None:
        raise HTTPException(status_code=404, detail="Không tìm thấy khoản thu.")
    if receipt["confirmed_at"] is not None:
        db.rollback()
        return success_response(
            data={
                "receiptId": receipt_id,
                "installment": receipt["installment"],
                "amount": receipt["amount"],
                "confirmedAt": receipt["confirmed_at"],
                "replayed": True,
            },
            settings=request.app.state.settings,
        )
    confirmed = query_one(
        db,
        query.SELECT_CONTRACT_PAYMENT_RECEIPTS_03,
        {"contract": contract_id},
    )
    total_paid = int(confirmed["total"]) if confirmed else 0
    if contract["total_amount"] is not None and total_paid + int(receipt["amount"]) > int(
        contract["total_amount"]
    ):
        raise HTTPException(
            status_code=409, detail="Xác nhận khoản thu này sẽ vượt giá trị hợp đồng."
        )
    receipt = query_one(
        db,
        query.UPDATE_CONTRACT_PAYMENT_RECEIPTS_04,
        {"receipt": receipt_id, "contract": contract_id, "actor": principal.user_id},
    )
    if receipt is None:
        raise HTTPException(status_code=409, detail="Khoản thu vừa được xác nhận ở phiên khác.")
    confirmation_document = create_payment_receipt_document(db, receipt_id, principal.user_id)
    receipt["confirmationDocument"] = confirmation_document
    settle_payment_requests(db, contract_id)
    if contract and contract["project_id"]:
        sites = query_many(
            db,
            query.SELECT_SITES_05,
            {"project": contract["project_id"]},
        )
        for site in sites:
            _record_event(
                db,
                site["id"],
                principal,
                "PAYMENT_CONFIRMED",
                entity_id=receipt_id,
                details={"installment": receipt["installment"], "amount": receipt["amount"]},
            )
    db.commit()
    return success_response(data=receipt, settings=request.app.state.settings)
