"""Điều phối API quy trình kỹ thuật."""

import json
from typing import Annotated, Literal
from uuid import UUID

from fastapi import HTTPException, Path, Request

from app.core.database import execute_query, query_one
from app.core.responses import ApiResponse, success_response
from app.modules.commercial.shared import (
    ensure_payment_request,
)
from app.modules.qt_kt_workflow.api_wf11_save_workflow_form import query
from app.modules.qt_kt_workflow.models import WorkflowForm
from app.modules.qt_kt_workflow.shared import (
    DB,
    Principal,
    _has_responsibility,
    _has_sent_task,
    _load_workflow,
    _record_event,
    _require_responsibility,
    _validate_bm01_optional_fields,
)


# Lưu nháp hoặc gửi phiên bản BM-01 đến BM-11.
def save_workflow_form(
    site_id: Annotated[UUID, Path()],
    form_code: Literal[
        "BM-01",
        "BM-02",
        "BM-03",
        "BM-04",
        "BM-05",
        "BM-06",
        "BM-07",
        "BM-08",
        "BM-09",
        "BM-10",
        "BM-11",
    ],
    payload: WorkflowForm,
    principal: Principal,
    db: DB,
    request: Request,
) -> ApiResponse:
    workflow = _load_workflow(db, site_id, principal, lock=True)
    if workflow["legacyReviewRequired"]:
        raise HTTPException(
            status_code=409, detail="Công trình cũ cần được đối chiếu trước khi sửa biểu mẫu."
        )
    if (
        form_code == "BM-01"
        and principal.role not in {"SALE", "TECHNICIAN"}
        and not _has_responsibility(db, principal.user_id, "TECHNICAL_MANAGER")
    ):
        raise HTTPException(status_code=403, detail="Chức trách không được cập nhật BM-01.")
    if form_code == "BM-11":
        _require_responsibility(db, principal.user_id, "MAINTENANCE")
    elif form_code in {
        "BM-02",
        "BM-03",
        "BM-04",
        "BM-05",
        "BM-06",
        "BM-07",
        "BM-08",
        "BM-09",
    }:
        sale_handover = (
            form_code == "BM-09"
            and principal.role == "SALE"
            and workflow["currentStep"] == 14
            and workflow["saleId"] == principal.user_id
        )
        if not sale_handover and workflow["technicianId"] != principal.user_id:
            _require_responsibility(db, principal.user_id, "TECHNICAL_MANAGER")
    elif form_code == "BM-10" and principal.role not in {"SALE", "TECHNICIAN"}:
        _require_responsibility(db, principal.user_id, "TECHNICAL_MANAGER")
    status = "SUBMITTED" if payload.submit else "DRAFT"
    house_type = payload.payload.get("houseType")
    elevator_type = payload.payload.get("elevatorType")
    floor_count = payload.payload.get("floorCount")
    if house_type is not None and house_type not in {"NEW", "RENOVATION"}:
        raise HTTPException(status_code=422, detail="houseType trong BM-01 không hợp lệ.")
    if elevator_type is not None and elevator_type not in {"GLASS", "MASONRY"}:
        raise HTTPException(status_code=422, detail="elevatorType trong BM-01 không hợp lệ.")
    if floor_count is not None and (
        isinstance(floor_count, bool)
        or not isinstance(floor_count, int)
        or not 1 <= floor_count <= 100
    ):
        raise HTTPException(status_code=422, detail="floorCount trong BM-01 phải từ 1 đến 100.")
    if form_code == "BM-01" and payload.submit:
        _validate_bm01_optional_fields(payload.payload)
    if (
        form_code
        in {
            "BM-02",
            "BM-03",
            "BM-04",
            "BM-05",
            "BM-06",
            "BM-07",
            "BM-08",
            "BM-09",
        }
        and payload.submit
    ):
        evidence_refs = payload.payload.get("evidenceRefs")
        if (
            not isinstance(evidence_refs, list)
            or not evidence_refs
            or any(not isinstance(ref, str) or not ref.strip() for ref in evidence_refs)
            or len({ref.strip() for ref in evidence_refs if isinstance(ref, str)})
            != len(evidence_refs)
        ):
            raise HTTPException(
                status_code=422, detail=f"{form_code} cần ảnh hoặc PDF bằng chứng riêng."
            )
        evidence_count = query_one(
            db,
            query.SELECT_SITE_WORKFLOW_EVIDENCE_01,
            {"site": site_id, "refs": evidence_refs},
        )
        if evidence_count is None or int(evidence_count["total"]) != len(evidence_refs):
            raise HTTPException(
                status_code=422,
                detail=f"Bằng chứng {form_code} phải nằm trong kho của công trình này.",
            )
    latest = query_one(
        db,
        query.SELECT_SITE_WORKFLOW_FORMS_02,
        {"site": site_id, "code": form_code, "sequence": payload.sequenceNumber},
    )
    latest_version = int(latest["version"] or 0) if latest else 0
    sale_handover = (
        form_code == "BM-09"
        and principal.role == "SALE"
        and workflow["currentStep"] == 14
        and workflow["saleId"] == principal.user_id
    )
    if sale_handover:
        prior = query_one(
            db,
            query.SELECT_SITE_WORKFLOW_FORMS_03,
            {"site": site_id, "sequence": payload.sequenceNumber},
        )
        if prior is None:
            raise HTTPException(
                status_code=409,
                detail="KD chỉ được ghi phần bàn giao sau khi BM-09 kỹ thuật đã có dữ liệu.",
            )
        previous_payload_raw = prior["payload"]
        previous_payload = previous_payload_raw if isinstance(previous_payload_raw, dict) else {}
        previous_checks_raw = previous_payload.get("checks")
        previous_checks = previous_checks_raw if isinstance(previous_checks_raw, dict) else {}
        next_checks_raw = payload.payload.get("checks")
        next_checks = next_checks_raw if isinstance(next_checks_raw, dict) else {}
        changed_top_level = {
            key
            for key in set(previous_payload) | set(payload.payload)
            if key != "checks" and previous_payload.get(key) != payload.payload.get(key)
        }
        changed_checklist = {
            key
            for key in set(previous_checks or {}) | set(next_checks or {})
            if (previous_checks or {}).get(key) != (next_checks or {}).get(key)
        }
        if not changed_top_level <= {
            "customerHandoverComplete",
            "handoverNotes",
            "handoverEvidenceRefs",
        } or not changed_checklist <= {"customerHandoverComplete"}:
            raise HTTPException(
                status_code=403,
                detail="KD chỉ được cập nhật xác nhận bàn giao, ghi chú và bằng chứng bàn giao.",
            )
        handover_notes = payload.payload.get("handoverNotes")
        if payload.submit and (
            payload.payload.get("customerHandoverComplete") is not True
            or not isinstance(handover_notes, str)
            or not handover_notes.strip()
            or not isinstance(payload.payload.get("handoverEvidenceRefs"), list)
        ):
            raise HTTPException(
                status_code=422,
                detail="KD cần xác nhận đã bàn giao và ghi chú nội dung bàn giao.",
            )
        handover_refs_raw = payload.payload.get("handoverEvidenceRefs")
        if not isinstance(handover_refs_raw, list) or not handover_refs_raw:
            raise HTTPException(status_code=422, detail="Cần đính kèm bằng chứng bàn giao.")
        handover_refs = [ref for ref in handover_refs_raw if isinstance(ref, str)]
        if len(handover_refs) != len(handover_refs_raw) or any(
            not ref.strip() for ref in handover_refs
        ):
            raise HTTPException(
                status_code=422,
                detail="Bằng chứng bàn giao có tham chiếu không hợp lệ.",
            )
        valid_handover_refs = query_one(
            db,
            query.SELECT_SITE_WORKFLOW_EVIDENCE_04,
            {"site": site_id, "refs": handover_refs},
        )
        if valid_handover_refs is None or int(valid_handover_refs["total"]) != len(handover_refs):
            raise HTTPException(
                status_code=422,
                detail="Bằng chứng bàn giao cần nằm trong kho chứng cứ của công trình.",
            )
    if form_code == "BM-05" and payload.submit:
        if workflow["currentStep"] != 6 or _has_sent_task(db, site_id, "PRODUCTION_ORDER", 6):
            raise HTTPException(409, "Không thể thay đổi BM-05 sau khi gửi đơn sản xuất.")
        execute_query(
            db,
            query.UPDATE_SITE_WORKFLOWS_05,
            {"site": site_id},
        )
    if payload.version < latest_version:
        raise HTTPException(status_code=409, detail="Không thể ghi đè phiên bản biểu mẫu cũ.")
    old = query_one(
        db,
        query.SELECT_SITE_WORKFLOW_FORMS_06,
        {
            "site": site_id,
            "code": form_code,
            "sequence": payload.sequenceNumber,
            "version": payload.version,
        },
    )
    if old is not None and old["status"] != "DRAFT":
        raise HTTPException(
            status_code=409, detail="Biểu mẫu đã gửi phải được sửa trong phiên bản mới."
        )
    if old is None and payload.version != latest_version + 1:
        raise HTTPException(
            status_code=409,
            detail=f"Phiên bản tiếp theo phải là {latest_version + 1}.",
        )
    if old is None:
        result = query_one(
            db,
            query.INSERT_SITE_WORKFLOW_FORMS_07,
            {
                "site": site_id,
                "code": form_code,
                "sequence": payload.sequenceNumber,
                "version": payload.version,
                "status": status,
                "payload": json.dumps(payload.payload, ensure_ascii=False),
                "submitted": payload.submit,
                "actor": principal.user_id,
            },
        )
    else:
        result = query_one(
            db,
            query.UPDATE_SITE_WORKFLOW_FORMS_08,
            {
                "id": old["id"],
                "status": status,
                "payload": json.dumps(payload.payload, ensure_ascii=False),
                "submitted": payload.submit,
                "actor": principal.user_id,
            },
        )
    if result is None:
        raise HTTPException(status_code=500, detail="Không lưu được biểu mẫu.")
    if form_code == "BM-01":
        execute_query(
            db,
            query.UPDATE_SITE_WORKFLOWS_09,
            {
                "site": site_id,
                "house": house_type,
                "elevator": elevator_type,
                "floors": floor_count,
            },
        )
    _record_event(
        db,
        site_id,
        principal,
        "FORM_SUBMITTED",
        step=workflow["currentStep"],
        entity_id=result["formId"],
        details={"formCode": form_code, "status": status, "sequenceNumber": payload.sequenceNumber},
    )
    if (
        form_code == "BM-09"
        and payload.submit
        and payload.payload.get("inspectionPassed") is True
        and payload.payload.get("customerHandoverComplete") is True
        and workflow["contractId"] is not None
    ):
        ensure_payment_request(
            db,
            workflow["contractId"],
            "HANDOVER",
            site_id=site_id,
            actor_id=principal.user_id,
        )
    db.commit()
    return success_response(data=result, settings=request.app.state.settings)
