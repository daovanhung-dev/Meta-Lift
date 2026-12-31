"""Điều phối API bảo trì."""

import json
from datetime import UTC, datetime, timedelta
from typing import Any
from uuid import UUID
from zoneinfo import ZoneInfo

from fastapi import HTTPException, Request

from app.core.database import execute_query, query_many, query_one
from app.core.responses import ApiResponse, success_response
from app.modules.guest.shared import audit_guest_action
from app.modules.maintenance.api_mt05_complete import query
from app.modules.maintenance.models import Result
from app.modules.maintenance.reminders import supersede_service_reminders
from app.modules.maintenance.service import DB, Tech, _add_calendar_months, schedule


# Hoàn tất BM-11 sau check-in, lưu chữ ký/ảnh và lập kỳ sau từ ngày thực hiện.
def complete(identifier: UUID, body: Result, request: Request, db: DB, tech: Tech) -> ApiResponse:
    settings = request.app.state.settings
    maintenance_role = query_one(
        db,
        query.SQL_01,
        {"actor": tech.user_id},
    )
    if maintenance_role is None:
        raise HTTPException(403, "Cần chức trách Phòng Bảo trì để hoàn tất BM-11.")
    scheduled = query_one(
        db,
        query.SQL_02,
        {"id": identifier, "actor": tech.user_id},
    )
    if scheduled is None or scheduled["status"] != "SCHEDULED":
        raise HTTPException(409, "Lịch bảo trì không còn hoạt động hoặc không thuộc bạn.")
    if scheduled["legacy_review_required"] or scheduled["current_step"] != 16:
        raise HTTPException(409, "Cần đối chiếu dự án và hoàn tất bàn giao trước khi bảo trì.")
    checkin_row = query_one(
        db,
        query.SQL_03,
        {"id": identifier, "actor": tech.user_id},
    )
    if checkin_row is None or checkin_row["status"] != "APPROVED":
        raise HTTPException(409, "Cần check-in được chấp nhận trước khi hoàn tất BM-11.")
    tolerance = timedelta(seconds=settings.constants.client_clock_skew_tolerance_seconds)
    server_now = datetime.now(UTC)
    if body.performedAt is not None:
        if body.performedAt > server_now + tolerance:
            raise HTTPException(422, "Ngày thực hiện không thể ở tương lai.")
        performed_at = min(body.performedAt.astimezone(UTC), server_now)
    else:
        performed_at = server_now
    business_date = performed_at.astimezone(ZoneInfo(settings.constants.business_timezone)).date()
    if business_date < scheduled["scheduled_at"]:
        raise HTTPException(422, "Ngày thực hiện không được trước ngày hẹn đã xác nhận.")
    template = query_one(
        db,
        query.SQL_04,
        {"id": body.templateId, "type": scheduled["elevator_type"]},
    )
    if template is None:
        raise HTTPException(409, "BM-11 cần mẫu đang hiệu lực đúng loại thang.")
    expected_items = list(template["items"])
    actual_items = [item.item for item in body.checklist]
    if actual_items != expected_items or not all(item.completed for item in body.checklist):
        raise HTTPException(422, "Cần hoàn thành đúng toàn bộ hạng mục trong mẫu BM-11.")
    evidence_refs = [
        body.homeownerSignatureRef,
        body.technicianSignatureRef,
        *body.photos.values(),
    ]
    evidence = query_many(
        db,
        query.SQL_05,
        {"site": scheduled["site_id"], "refs": evidence_refs},
    )
    by_ref = {str(item["mediaRef"]): item["evidenceType"] for item in evidence}
    if len(by_ref) != len(set(evidence_refs)):
        raise HTTPException(
            status_code=422, detail="Chữ ký hoặc ảnh chưa được tải lên công trình này."
        )
    if len(set(evidence_refs)) != len(evidence_refs):
        raise HTTPException(422, "Mỗi vị trí ảnh và chữ ký cần một tệp riêng.")
    if any(by_ref[ref] != "SIGNATURE" for ref in evidence_refs[:2]):
        raise HTTPException(status_code=422, detail="Hai chữ ký phải là ảnh ký đã tải lên.")
    if any(by_ref[ref] != "PHOTO" for ref in evidence_refs[2:]):
        raise HTTPException(
            status_code=422, detail="Năm ảnh hiện trạng phải được tải lên đúng loại."
        )
    expected_next = _add_calendar_months(business_date, 2)
    next_date = body.nextScheduledAt or expected_next
    if next_date <= business_date:
        raise HTTPException(
            status_code=422, detail="Ngày bảo trì tiếp theo phải sau ngày thực hiện."
        )
    if next_date != expected_next and not (body.nextScheduleReason or "").strip():
        raise HTTPException(status_code=422, detail="Đổi ngày kỳ sau cần nêu lý do.")
    completed = query_one(
        db,
        query.SQL_06,
        {"id": identifier, "actor": tech.user_id, "performed": performed_at},
    )
    if completed is None:
        raise HTTPException(409, "Lịch vừa được hoàn tất ở phiên khác.")
    checklist = [item.model_dump(mode="json") for item in body.checklist]
    execute_query(
        db,
        query.SQL_07,
        {
            "id": identifier,
            "actor": tech.user_id,
            "performed": performed_at,
            "notes": body.notes,
            "checklist": json.dumps(checklist, ensure_ascii=False),
            "evidence": json.dumps(evidence_refs),
            "template": body.templateId,
            "homeowner": body.homeownerName,
            "homeowner_signature": body.homeownerSignatureRef,
            "technician_signature": body.technicianSignatureRef,
            "photos": json.dumps(list(body.photos.values())),
            "next_date": next_date,
        },
    )
    supersede_service_reminders(db, identifier)
    next_id = schedule(
        db,
        settings,
        completed["site_id"],
        performed_at,
        scheduled_at=next_date,
    )
    execute_query(
        db,
        query.SQL_08,
        {"id": identifier, "next": next_id},
    )
    if next_date != expected_next:
        execute_query(
            db,
            query.SQL_09,
            {
                "id": next_id,
                "previous": expected_next,
                "next": next_date,
                "reason": (body.nextScheduleReason or "").strip(),
                "actor": tech.user_id,
            },
        )
    form_payload: dict[str, Any] = {
        "templateId": str(body.templateId),
        "performedAt": performed_at.isoformat(),
        "checklist": checklist,
        "homeownerName": body.homeownerName,
        "homeownerSignatureRef": body.homeownerSignatureRef,
        "technicianSignatureRef": body.technicianSignatureRef,
        "photos": body.photos,
        "notes": body.notes,
        "nextScheduledAt": next_date.isoformat(),
        "nextScheduleReason": body.nextScheduleReason,
    }
    form_sequence = query_one(
        db,
        query.SQL_10,
        {"site": completed["site_id"]},
    )
    sequence_number = int(form_sequence["sequence"]) if form_sequence else 1
    if sequence_number > 1000:
        raise HTTPException(409, "Đã đạt giới hạn lưu trữ 1.000 phiếu BM-11 cho công trình.")
    form = query_one(
        db,
        query.SQL_11,
        {
            "site": completed["site_id"],
            "sequence": sequence_number,
            "payload": json.dumps(form_payload, ensure_ascii=False),
            "actor": tech.user_id,
        },
    )
    execute_query(
        db,
        query.SQL_12,
        {
            "site": completed["site_id"],
            "performed": performed_at,
            "actor": tech.user_id,
        },
    )
    execute_query(
        db,
        query.SQL_13,
        {
            "site": completed["site_id"],
            "actor": tech.user_id,
            "form": form["id"] if form else None,
            "details": json.dumps(
                {"serviceScheduleId": str(identifier), "nextScheduleId": str(next_id)}
            ),
        },
    )
    audit_guest_action(
        db,
        actor_id=tech.user_id,
        actor_role=tech.role,
        action="SERVICE_COMPLETED",
        entity_type="SERVICE_SCHEDULE",
        entity_id=identifier,
    )
    db.commit()
    return success_response(
        data={"nextScheduleId": next_id, "nextScheduledAt": next_date},
        settings=settings,
    )
