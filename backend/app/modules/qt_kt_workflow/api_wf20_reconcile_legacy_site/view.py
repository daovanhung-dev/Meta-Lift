"""Điều phối API quy trình kỹ thuật."""

from typing import Annotated
from uuid import UUID

from fastapi import HTTPException, Path, Request

from app.core.database import execute_query, query_one
from app.core.responses import ApiResponse, success_response
from app.modules.qt_kt_workflow.api_wf20_reconcile_legacy_site import query
from app.modules.qt_kt_workflow.models import LegacyReconciliation
from app.modules.qt_kt_workflow.shared import (
    DB,
    Principal,
    _load_workflow,
    _record_event,
    _require_responsibility,
)


# Đối chiếu hồ sơ cũ và yêu cầu duyệt BM-01 trước khi mở bước kế tiếp.
def reconcile_legacy_site(
    site_id: Annotated[UUID, Path()],
    payload: LegacyReconciliation,
    principal: Principal,
    db: DB,
    request: Request,
) -> ApiResponse:
    workflow = _load_workflow(db, site_id, principal, lock=True)
    _require_responsibility(db, principal.user_id, "TECHNICAL_MANAGER")
    if not workflow["legacyReviewRequired"]:
        raise HTTPException(status_code=409, detail="Hồ sơ này không chờ đối chiếu.")
    technician = query_one(
        db,
        query.SELECT_USER_ACCOUNTS_01,
        {"id": payload.technicianId},
    )
    if technician is None:
        raise HTTPException(status_code=404, detail="Không tìm thấy Kỹ thuật viên.")
    execute_query(
        db,
        query.UPDATE_SITE_WORKFLOWS_02,
        {
            "site": site_id,
            "house": payload.houseType,
            "elevator": payload.elevatorType,
            "floors": payload.floorCount,
            "technician": payload.technicianId,
        },
    )
    execute_query(
        db,
        query.UPDATE_SITE_WORKFLOW_STEPS_03,
        {"site": site_id, "actor": principal.user_id, "steps": payload.completedSteps},
    )
    execute_query(
        db,
        query.UPDATE_SITE_WORKFLOWS_04,
        {"site": site_id, "step": payload.currentStep},
    )
    execute_query(
        db,
        query.UPDATE_SITES_05,
        {"site": site_id, "floors": payload.floorCount},
    )
    execute_query(
        db,
        query.INSERT_SITE_WORKFLOW_ASSIGNMENTS_06,
        {"site": site_id, "technician": payload.technicianId, "actor": principal.user_id},
    )
    _record_event(
        db,
        site_id,
        principal,
        "LEGACY_RECONCILED",
        details={
            "confirmation": payload.confirmation,
            "currentStep": payload.currentStep,
            "completedSteps": payload.completedSteps,
        },
    )
    db.commit()
    return success_response(
        data={"siteId": site_id, "reconciled": True, "technicianId": payload.technicianId},
        settings=request.app.state.settings,
    )
