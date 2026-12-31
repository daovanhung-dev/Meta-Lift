"""Điều phối API quy trình kỹ thuật."""

from typing import Annotated
from uuid import UUID

from fastapi import HTTPException, Path

from app.core.database import query_one
from app.core.responses import ApiResponse, success_response
from app.modules.qt_kt_workflow.api_wf16_get_maintenance_template import query
from app.modules.qt_kt_workflow.shared import (
    DB,
    Principal,
    _load_workflow,
)


# Trả mẫu BM-11 đang hiệu lực theo loại thang của công trình.
def get_maintenance_template(
    site_id: Annotated[UUID, Path()],
    principal: Principal,
    db: DB,
) -> ApiResponse:
    workflow = _load_workflow(db, site_id, principal)
    if workflow["elevatorType"] is None:
        raise HTTPException(status_code=409, detail="BM-01 chưa xác định được loại thang.")
    template = query_one(
        db,
        query.SELECT_SERVICE_MAINTENANCE_TEMPLATES_01,
        {"type": workflow["elevatorType"]},
    )
    if template is None:
        raise HTTPException(status_code=409, detail="Chưa có mẫu BM-11 được TP Kỹ thuật duyệt.")
    return success_response(data=template)
