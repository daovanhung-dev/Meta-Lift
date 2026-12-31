"""Điều phối API quy trình kỹ thuật."""

from typing import Annotated
from uuid import UUID

from fastapi import HTTPException, Path, Request

from app.core.database import execute_query
from app.core.responses import ApiResponse, success_response
from app.modules.qt_kt_workflow.api_wf17_set_measurement_plan import query
from app.modules.qt_kt_workflow.models import MeasurementPlan
from app.modules.qt_kt_workflow.shared import (
    DB,
    Principal,
    _load_workflow,
    _record_event,
    _require_responsibility,
)


# Lưu và duyệt lịch tầng khảo sát riêng cho công trình ngoài bảng chuẩn.
def set_measurement_plan(
    site_id: Annotated[UUID, Path()],
    payload: MeasurementPlan,
    principal: Principal,
    db: DB,
    request: Request,
) -> ApiResponse:
    workflow = _load_workflow(db, site_id, principal, lock=True)
    _require_responsibility(db, principal.user_id, "TECHNICAL_MANAGER")
    floor_count = workflow["floorCount"]
    if floor_count in {3, 4, 5, 6, 7}:
        raise HTTPException(status_code=409, detail="Nhà từ 3-7 tầng dùng lịch khảo sát chuẩn.")
    if floor_count is None or any(floor > floor_count for floor in payload.floors):
        raise HTTPException(
            status_code=422, detail="Tầng khảo sát phải nằm trong số tầng công trình."
        )
    execute_query(
        db,
        query.UPDATE_SITE_WORKFLOWS_01,
        {"site": site_id, "floors": payload.floors, "actor": principal.user_id},
    )
    _record_event(
        db,
        site_id,
        principal,
        "FORM_DECIDED",
        step=4,
        details={"plannedMeasurementFloors": payload.floors, "reason": payload.reason},
    )
    db.commit()
    return success_response(
        data={"siteId": site_id, "floors": payload.floors, "approved": True},
        settings=request.app.state.settings,
    )
