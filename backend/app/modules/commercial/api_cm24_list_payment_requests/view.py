"""Điều phối API hồ sơ thương mại."""

from uuid import UUID

from app.core.database import query_many
from app.core.responses import ApiResponse, success_response
from app.modules.commercial.api_cm24_list_payment_requests import query
from app.modules.commercial.shared import (
    DB,
    Principal,
    _require_contract_finance_access,
)


# Trả danh sách đề nghị thu, trạng thái phát hành và số tiền từng mốc.
def list_payment_requests(contract_id: UUID, principal: Principal, db: DB) -> ApiResponse:
    _require_contract_finance_access(db, principal, contract_id)
    rows = query_many(
        db,
        query.SELECT_COMMERCIAL_PAYMENT_REQUESTS_01,
        {"contract": contract_id},
    )
    return success_response(data=rows)
