"""Điều phối API hồ sơ thương mại."""

from uuid import UUID

from fastapi import HTTPException, Request

from app.core.database import query_one
from app.core.responses import ApiResponse, success_response
from app.modules.commercial.api_cm25_issue_payment_request import query
from app.modules.commercial.shared import (
    DB,
    Principal,
    issue_payment_request,
)


# Phát hành đề nghị sau khi Kế toán hoặc Admin toàn hệ thống đã kiểm tra.
def issue_payment_request_endpoint(
    payment_request_id: UUID, principal: Principal, db: DB, request: Request
) -> ApiResponse:
    is_global_admin = principal.role == "ADMIN" and principal.admin_scope == "GLOBAL"
    is_accounting = (
        query_one(
            db,
            query.SELECT_STAFF_RESPONSIBILITIES_01,
            {"user": principal.user_id},
        )
        is not None
    )
    if not is_global_admin and not is_accounting:
        raise HTTPException(status_code=403, detail="Cần chức trách Kế toán để phát hành đề nghị.")
    row = query_one(
        db,
        query.SELECT_COMMERCIAL_PAYMENT_REQUESTS_02,
        {"id": payment_request_id},
    )
    if row is None:
        raise HTTPException(status_code=404, detail="Không tìm thấy đề nghị thanh toán.")
    if row["status"] == "DRAFT":
        result = issue_payment_request(db, payment_request_id, principal.user_id)
    elif row["status"] in {"ISSUED", "SENT", "SATISFIED"}:
        result = row
    else:
        raise HTTPException(status_code=409, detail="Đề nghị thanh toán đã bị hủy.")
    db.commit()
    return success_response(data=result, settings=request.app.state.settings)
