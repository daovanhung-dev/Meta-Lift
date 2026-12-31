"""Điều phối API quy trình kỹ thuật."""

import json

from fastapi import Request

from app.core.database import execute_query, query_one
from app.core.responses import ApiResponse, success_response
from app.modules.qt_kt_workflow.api_wf14_create_maintenance_template import query
from app.modules.qt_kt_workflow.models import MaintenanceTemplate
from app.modules.qt_kt_workflow.shared import DB, Principal, _require_responsibility


# Tạo phiên bản BM-11 ở trạng thái nháp, tối đa mười hạng mục.
def create_maintenance_template(
    payload: MaintenanceTemplate,
    principal: Principal,
    db: DB,
    request: Request,
) -> ApiResponse:
    _require_responsibility(db, principal.user_id, "MAINTENANCE")
    execute_query(
        db,
        query.SELECT_DATA_01,
        {"lock_key": f"qt-kt-bm11:{payload.elevatorType}"},
    )
    previous = query_one(
        db,
        query.SELECT_SERVICE_MAINTENANCE_TEMPLATES_02,
        {"type": payload.elevatorType},
    )
    version = int(previous["version"] or 0) + 1 if previous else 1
    template = query_one(
        db,
        query.INSERT_SERVICE_MAINTENANCE_TEMPLATES_03,
        {
            "type": payload.elevatorType,
            "version": version,
            "items": json.dumps(payload.items, ensure_ascii=False),
            "actor": principal.user_id,
        },
    )
    db.commit()
    return success_response(data=template, settings=request.app.state.settings)
