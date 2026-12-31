"""Điều phối API bảo trì."""

from uuid import UUID

from fastapi import HTTPException, Request

from app.core.database import query_one
from app.core.responses import ApiResponse, success_response
from app.modules.guest.shared import audit_guest_action
from app.modules.maintenance.api_mt08_submit_maintenance_feedback import query
from app.modules.maintenance.models import ServiceFeedbackRequest
from app.modules.maintenance.service import DB, Guest


# Ghi một đánh giá bất biến của khách hàng cho lượt bảo trì đã hoàn tất.
def submit_maintenance_feedback(
    project: UUID,
    schedule_id: UUID,
    body: ServiceFeedbackRequest,
    request: Request,
    db: DB,
    guest: Guest,
) -> ApiResponse:
    settings = request.app.state.settings
    row = query_one(
        db,
        query.SQL_01,
        {"project": project, "schedule_id": schedule_id, "actor": guest.user_id},
    )
    if row is None:
        raise HTTPException(404, "Không tìm thấy lượt bảo trì.")
    if row["status"] != "COMPLETED" or row["technician_id"] is None:
        raise HTTPException(409, "Chỉ có thể đánh giá sau khi lượt bảo trì hoàn tất.")
    feedback = query_one(
        db,
        query.SQL_02,
        {
            "schedule_id": schedule_id,
            "project": project,
            "technician_id": row["technician_id"],
            "actor": guest.user_id,
            "customer_display_name": row["customerDisplayName"],
            "rating": body.rating,
            "comment": body.comment,
        },
    )
    if feedback is None:
        db.rollback()
        raise HTTPException(409, "Khách hàng đã đánh giá lượt bảo trì này.")
    audit_guest_action(
        db,
        actor_id=guest.user_id,
        actor_role=guest.role,
        action="GUEST_SERVICE_FEEDBACK_SUBMITTED",
        entity_type="SERVICE_FEEDBACK",
        entity_id=feedback["feedbackId"],
    )
    db.commit()
    return success_response(
        business_code=settings.constants.visit_feedback_created,
        data=feedback,
        settings=settings,
    )
