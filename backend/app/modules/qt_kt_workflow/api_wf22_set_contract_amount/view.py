"""Điều phối API quy trình kỹ thuật."""

from typing import Annotated
from uuid import UUID

from fastapi import HTTPException, Path, Request

from app.core.database import execute_query, query_one
from app.core.responses import ApiResponse, success_response
from app.modules.commercial.shared import (
    ensure_payment_request,
)
from app.modules.qt_kt_workflow.api_wf22_set_contract_amount import query
from app.modules.qt_kt_workflow.models import ContractAmount
from app.modules.qt_kt_workflow.shared import DB, Principal


# Tạo giá trị hợp đồng trước khi bắt đầu ghi nhận các đợt thu.
def set_contract_amount(
    contract_id: Annotated[UUID, Path()],
    payload: ContractAmount,
    principal: Principal,
    db: DB,
    request: Request,
) -> ApiResponse:
    contract = query_one(
        db,
        query.SELECT_CONTRACTS_01,
        {"id": contract_id},
    )
    if contract is None:
        raise HTTPException(status_code=404, detail="Không tìm thấy hợp đồng.")
    if contract["sale_id"] != principal.user_id:
        raise HTTPException(
            status_code=403, detail="Chỉ Sale phụ trách được nhập giá trị hợp đồng."
        )
    if contract["status"] != "SIGNED":
        raise HTTPException(status_code=409, detail="Chỉ nhập giá trị cho hợp đồng đã ký.")
    if payload.totalAmount < 30_000_000:
        raise HTTPException(status_code=422, detail="Giá trị hợp đồng phải từ 30 triệu VND.")
    if contract["total_amount"] is not None and contract["total_amount"] != payload.totalAmount:
        raise HTTPException(
            status_code=409, detail="Giá trị hợp đồng đã được ghi nhận, cần quy trình điều chỉnh."
        )
    existing_receipts = query_one(
        db,
        query.SELECT_CONTRACT_PAYMENT_RECEIPTS_02,
        {"id": contract_id},
    )
    if existing_receipts and int(existing_receipts["total"]) > payload.totalAmount:
        raise HTTPException(
            status_code=409,
            detail="Giá trị hợp đồng không thể nhỏ hơn tổng khoản thu đã ghi nhận.",
        )
    execute_query(
        db,
        query.UPDATE_CONTRACTS_03,
        {"id": contract_id, "amount": payload.totalAmount},
    )
    payment_request = ensure_payment_request(
        db,
        contract_id,
        "DEPOSIT",
        actor_id=principal.user_id,
    )
    db.commit()
    return success_response(
        data={
            "contractId": contract_id,
            "totalAmount": payload.totalAmount,
            "paymentRequest": payment_request,
        },
        settings=request.app.state.settings,
    )
