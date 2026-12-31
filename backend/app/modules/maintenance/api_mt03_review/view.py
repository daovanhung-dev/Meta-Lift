"""Điều phối API bảo trì."""

from uuid import UUID

from fastapi import HTTPException, Request

from app.core.database import query_one
from app.core.responses import ApiResponse, success_response
from app.modules.guest.shared import audit_guest_action
from app.modules.maintenance.api_mt03_review import query
from app.modules.maintenance.service import (
    DB,
    Admin,
)


# Duyệt ngoại lệ có ảnh và lý do, ghi nhận người quyết định.
def review(identifier: UUID, approved: bool, request: Request, db: DB, admin: Admin) -> ApiResponse:
    status = "APPROVED" if approved else "REJECTED"
    row = query_one(
        db,
        query.SQL_01,
        dict(status=status, actor=admin.user_id, id=identifier),
    )
    if not row:
        raise HTTPException(409)
    audit_guest_action(
        db,
        actor_id=admin.user_id,
        actor_role=admin.role,
        action="SERVICE_" + status,
        entity_type="SERVICE_SCHEDULE",
        entity_id=identifier,
    )
    db.commit()
    return success_response(data={"status": status}, settings=request.app.state.settings)
