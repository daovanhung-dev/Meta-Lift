"""Điều phối API thông tin chủ nhà."""

from uuid import UUID, uuid4

from fastapi import Request
from fastapi.responses import JSONResponse
from sqlalchemy.exc import IntegrityError

from app.core.database import execute_query, query_one
from app.core.responses import ApiResponse, error_response, success_response
from app.core.security.password import hash_password
from app.modules.admin.shared import _command_complete
from app.modules.sale.api_on01_save_owner import query
from app.modules.sale.onboarding import (
    Database,
    Key,
    Owner,
    Sale,
)
from app.modules.sale.shared import _audit_sale, _begin_command


# Tạo tài khoản và liên kết hoặc cập nhật địa chỉ đang chờ xác nhận.
def save_owner(
    project_id: UUID, payload: Owner, request: Request, sale: Sale, db: Database, key: Key
) -> ApiResponse | JSONResponse:
    settings = request.app.state.settings
    op = "sale.save_owner"
    _, replay = _begin_command(
        db, settings, sale.user_id, op, key, payload.model_dump() | {"project": str(project_id)}
    )
    if replay is not None:
        return replay
    params = {"project": project_id, "sale": sale.user_id, **payload.model_dump()}
    project = query_one(
        db,
        query.SQL_01,
        params,
    )
    if not project or project["address_status"] not in ("PENDING", "CHANGES_REQUESTED"):
        db.rollback()
        return error_response(
            status_code=409, message="Hồ sơ chưa thể cập nhật.", settings=settings
        )
    params.update(customer=project["customer_id"], phone=project["owner_phone"])
    if project["customer_account_id"] and project["address_status"] == "PENDING":
        db.rollback()
        return error_response(
            status_code=409, message="Đang chờ khách xác nhận địa chỉ.", settings=settings
        )
    username = None
    try:
        if not project["customer_account_id"]:
            username = "ml" + uuid4().hex
            account = query_one(
                db,
                query.SQL_02,
                params
                | {
                    "username": username,
                    "password": hash_password(settings.constants.customer_initial_password),
                },
            )
            assert account
            params["account"] = account["id"]
            execute_query(
                db,
                query.SQL_03,
                params,
            )
            execute_query(
                db,
                query.SQL_04,
                params,
            )
            execute_query(
                db,
                query.SQL_05,
                params,
            )
            execute_query(
                db,
                query.SQL_06,
                params,
            )
        execute_query(
            db,
            query.SQL_07,
            params,
        )
        execute_query(
            db,
            query.SQL_08,
            params,
        )
        execute_query(
            db,
            query.SQL_09,
            params,
        )
        execute_query(
            db,
            query.SQL_10,
            params,
        )
        _audit_sale(db, sale.user_id, "OWNER_SAVED", "PROJECT", project_id)
        data = {"username": username, "revision": project["address_revision"] + 1}
        _command_complete(db, sale.user_id, op, key, None, settings.constants.success, data, 200)
        db.commit()
        return success_response(data=data, settings=settings)
    except IntegrityError:
        db.rollback()
        return error_response(
            status_code=409,
            message="Số điện thoại đã có tài khoản. Hãy kiểm tra hồ sơ.",
            settings=settings,
        )
