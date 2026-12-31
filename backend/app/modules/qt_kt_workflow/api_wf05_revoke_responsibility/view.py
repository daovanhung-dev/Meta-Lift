"""Điều phối API quy trình kỹ thuật."""

from typing import Annotated, Literal
from uuid import UUID

from fastapi import HTTPException, Path, Request

from app.core.database import execute_query, query_one
from app.core.responses import ApiResponse, success_response
from app.modules.qt_kt_workflow.api_wf05_revoke_responsibility import query
from app.modules.qt_kt_workflow.shared import (
    DB,
    GlobalAdmin,
)


# Thu hồi chức trách đang hoạt động và ghi người thực hiện.
def revoke_responsibility(
    user_id: Annotated[UUID, Path()],
    responsibility: Literal["TECHNICAL_MANAGER", "ACCOUNTING", "MATERIALS", "MAINTENANCE"],
    principal: GlobalAdmin,
    db: DB,
    request: Request,
) -> ApiResponse:
    result = query_one(
        db,
        query.UPDATE_STAFF_RESPONSIBILITIES_01,
        {"user": user_id, "responsibility": responsibility, "actor": principal.user_id},
    )
    if result is None:
        raise HTTPException(status_code=404, detail="Không tìm thấy chức trách đang hoạt động.")
    execute_query(
        db,
        query.INSERT_STAFF_RESPONSIBILITY_EVENTS_02,
        {"user": user_id, "responsibility": responsibility, "actor": principal.user_id},
    )
    db.commit()
    return success_response(
        data={"userId": user_id, "responsibility": responsibility, "revoked": True},
        settings=request.app.state.settings,
    )
