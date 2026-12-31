"""Điều phối API quy trình kỹ thuật."""

from typing import Annotated
from uuid import UUID

from fastapi import HTTPException, Path, Request

from app.core.database import execute_query, query_one
from app.core.responses import ApiResponse, success_response
from app.modules.qt_kt_workflow.api_wf04_grant_responsibility import query
from app.modules.qt_kt_workflow.models import ResponsibilityCommand
from app.modules.qt_kt_workflow.shared import DB, GlobalAdmin


# Cấp chức trách chuyên môn cho nhân sự có tài khoản đang hoạt động.
def grant_responsibility(
    user_id: Annotated[UUID, Path()],
    payload: ResponsibilityCommand,
    principal: GlobalAdmin,
    db: DB,
    request: Request,
) -> ApiResponse:
    account = query_one(
        db,
        query.SELECT_USER_ACCOUNTS_01,
        {"user": user_id},
    )
    if (
        account is None
        or account["role"] not in {"ADMIN", "SALE", "TECHNICIAN"}
        or not account["is_active"]
    ):
        raise HTTPException(status_code=404, detail="Không tìm thấy nhân sự nội bộ đang hoạt động.")
    execute_query(
        db,
        query.INSERT_STAFF_RESPONSIBILITIES_02,
        {"user": user_id, "responsibility": payload.responsibility, "actor": principal.user_id},
    )
    execute_query(
        db,
        query.INSERT_STAFF_RESPONSIBILITY_EVENTS_03,
        {"user": user_id, "responsibility": payload.responsibility, "actor": principal.user_id},
    )
    db.commit()
    return success_response(
        data={"userId": user_id, "responsibility": payload.responsibility},
        settings=request.app.state.settings,
    )
