"""Điều phối API hồ sơ thương mại."""

from uuid import UUID

from fastapi import HTTPException, Request

from app.core.database import query_one
from app.core.responses import ApiResponse, success_response
from app.modules.commercial.api_cm22_retry_commercial_document import query
from app.modules.commercial.shared import (
    DB,
    Admin,
)


# Yêu cầu worker sinh lại tài liệu đang lỗi mà không tạo phiên bản trùng.
def retry_commercial_document(
    document_id: UUID, principal: Admin, db: DB, request: Request
) -> ApiResponse:
    if principal.admin_scope != "GLOBAL":
        raise HTTPException(
            status_code=403, detail="Chỉ Admin toàn hệ thống được thử lại tài liệu."
        )
    row = query_one(
        db,
        query.UPDATE_COMMERCIAL_DOCUMENTS_01,
        {"id": document_id},
    )
    if row is None:
        raise HTTPException(status_code=409, detail="Chỉ tài liệu lỗi mới được sinh lại.")
    db.commit()
    return success_response(data=row, settings=request.app.state.settings)
