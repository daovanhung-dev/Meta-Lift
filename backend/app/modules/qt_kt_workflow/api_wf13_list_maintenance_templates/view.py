"""Điều phối API quy trình kỹ thuật."""

from typing import Literal

from fastapi import HTTPException

from app.core.database import query_many
from app.core.responses import ApiResponse, success_response
from app.modules.qt_kt_workflow.api_wf13_list_maintenance_templates import query
from app.modules.qt_kt_workflow.shared import (
    DB,
    Principal,
    _has_responsibility,
)


# Liệt kê các mẫu BM-11 để Phòng Bảo trì quản lý và TP Kỹ thuật phê duyệt.
def list_maintenance_templates(
    principal: Principal,
    db: DB,
    elevator_type: Literal["GLASS", "MASONRY"] | None = None,
) -> ApiResponse:
    if not any(
        _has_responsibility(db, principal.user_id, responsibility)
        for responsibility in ("MAINTENANCE", "TECHNICAL_MANAGER")
    ):
        raise HTTPException(status_code=403, detail="Cần chức trách Bảo trì hoặc TP Kỹ thuật.")
    rows = query_many(
        db,
        query.SELECT_SERVICE_MAINTENANCE_TEMPLATES_01,
        {"type": elevator_type},
    )
    return success_response(data=rows)
