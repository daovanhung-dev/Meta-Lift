"""Điều phối API hồ sơ thương mại."""

from fastapi import HTTPException, Request

from app.core.database import query_one
from app.core.responses import ApiResponse, success_response
from app.modules.commercial.api_cm05_update_commercial_profile import query
from app.modules.commercial.models import CommercialProfileInput
from app.modules.commercial.shared import DB, Admin


# Admin cập nhật thông tin doanh nghiệp cho các tài liệu mới.
def update_commercial_profile(
    payload: CommercialProfileInput, principal: Admin, db: DB, request: Request
) -> ApiResponse:
    if principal.admin_scope != "GLOBAL":
        raise HTTPException(
            status_code=403, detail="Chỉ Admin toàn hệ thống được cập nhật hồ sơ công ty."
        )
    row = query_one(
        db,
        query.INSERT_COMMERCIAL_PROFILES_01,
        {
            "name": payload.companyName,
            "address": payload.companyAddress,
            "tax": payload.taxCode,
            "representative": payload.representative,
            "bank": payload.bankName,
            "account_name": payload.bankAccountName,
            "account": payload.bankAccountNumber,
            "actor": principal.user_id,
        },
    )
    db.commit()
    return success_response(data=row, settings=request.app.state.settings)
