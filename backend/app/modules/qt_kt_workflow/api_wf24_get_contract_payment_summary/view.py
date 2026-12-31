"""Điều phối API quy trình kỹ thuật."""

from typing import Annotated
from uuid import UUID

from fastapi import HTTPException, Path

from app.core.database import query_many, query_one
from app.core.responses import ApiResponse, success_response
from app.modules.qt_kt_workflow.api_wf24_get_contract_payment_summary import query
from app.modules.qt_kt_workflow.shared import (
    DB,
    Principal,
    _has_responsibility,
    _installment_due,
)


# Trả các khoản đã ghi, đã đối soát và số tiền còn thiếu từng đợt.
def get_contract_payment_summary(
    contract_id: Annotated[UUID, Path()],
    principal: Principal,
    db: DB,
) -> ApiResponse:
    contract = query_one(
        db,
        query.SELECT_CONTRACTS_01,
        {"id": contract_id},
    )
    if contract is None:
        raise HTTPException(status_code=404, detail="Không tìm thấy hợp đồng.")
    can_read = (principal.role == "ADMIN" and principal.admin_scope == "GLOBAL") or (
        principal.role == "SALE" and contract["sale_id"] == principal.user_id
    )
    can_read = can_read or _has_responsibility(db, principal.user_id, "ACCOUNTING")
    if not can_read:
        raise HTTPException(status_code=403, detail="Không có quyền xem khoản thu hợp đồng.")
    receipts = query_many(
        db,
        query.SELECT_CONTRACT_PAYMENT_RECEIPTS_02,
        {"contract": contract_id},
    )
    total_amount = int(contract["total_amount"]) if contract["total_amount"] is not None else None
    summary = {
        "contractId": contract_id,
        "status": contract["status"],
        "totalAmount": total_amount,
        "recordedTotal": sum(int(row["amount"]) for row in receipts),
        "confirmedTotal": sum(
            int(row["amount"]) for row in receipts if row["confirmedAt"] is not None
        ),
        "due": {
            installment: _installment_due(db, contract_id, installment, total_amount or 0)
            for installment in ("DEPOSIT", "PRODUCTION", "DELIVERY", "HANDOVER")
        },
        "receipts": receipts,
    }
    return success_response(data=summary)
