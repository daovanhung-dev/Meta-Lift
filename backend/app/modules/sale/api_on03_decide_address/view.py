"""Điều phối API thông tin chủ nhà."""

from uuid import UUID

from fastapi import Request
from fastapi.responses import JSONResponse

from app.core.database import execute_query, query_one
from app.core.responses import ApiResponse, error_response, success_response
from app.modules.admin.shared import _command_complete
from app.modules.sale.api_on03_decide_address import query
from app.modules.sale.onboarding import (
    AddressDecision,
    Customer,
    Database,
    Key,
)
from app.modules.sale.shared import _begin_command


# Xác nhận địa chỉ hoặc trả lại cho Sale với lý do.
def decide_address(
    project_id: UUID,
    payload: AddressDecision,
    request: Request,
    guest: Customer,
    db: Database,
    key: Key,
) -> ApiResponse | JSONResponse:
    settings = request.app.state.settings
    op = "guest.address"
    _, replay = _begin_command(
        db, settings, guest.user_id, op, key, payload.model_dump() | {"project": str(project_id)}
    )
    if replay is not None:
        return replay
    if not payload.confirmed and not payload.note:
        db.rollback()
        return error_response(
            status_code=422, message="Vui lòng nhập địa chỉ cần sửa.", settings=settings
        )
    status = "CONFIRMED" if payload.confirmed else "CHANGES_REQUESTED"
    row = query_one(
        db,
        query.SQL_01,
        {"id": project_id, "actor": guest.user_id, "status": status, **payload.model_dump()},
    )
    if not row:
        db.rollback()
        return error_response(
            status_code=409, message="Địa chỉ đã thay đổi. Hãy tải lại.", settings=settings
        )
    execute_query(
        db,
        query.SQL_02,
        {
            "sale": row["sale_id"],
            "id": project_id,
            "message": "Khách đã xác nhận địa chỉ."
            if payload.confirmed
            else "Khách yêu cầu sửa địa chỉ.",
        },
    )
    execute_query(
        db,
        query.SQL_03,
        {"actor": guest.user_id, "action": "ADDRESS_" + status, "id": project_id},
    )
    data = {"status": status}
    _command_complete(db, guest.user_id, op, key, None, settings.constants.success, data, 200)
    db.commit()
    return success_response(data=data, settings=settings)
