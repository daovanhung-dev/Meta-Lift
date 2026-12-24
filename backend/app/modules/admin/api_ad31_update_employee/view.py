"""View điều phối API AD31."""

import json
from typing import Annotated
from uuid import UUID

from fastapi import Depends, Header, Path, Request
from fastapi.responses import JSONResponse
from sqlalchemy.exc import IntegrityError, InterfaceError, OperationalError
from sqlalchemy.orm import Session

from app.core.config import Settings
from app.core.database import execute_query, get_db, query_many, query_one
from app.core.responses import ApiResponse, ErrorDetail, error_response, success_response
from app.core.security.authorization import AuthenticatedPrincipal
from app.modules.admin.api_ad31_update_employee import query
from app.modules.admin.api_ad31_update_employee.models import (
    EmployeeUpdated,
    UpdateEmployeeRequest,
)
from app.modules.admin.shared import (
    _command_complete,
    _command_start,
    _replayed_response,
    _validate_idempotency_key,
    get_global_admin,
)


# Che số điện thoại trong audit để không lưu PII đầy đủ.
def _masked_phone(value: object) -> str | None:
    if not isinstance(value, str):
        return None
    return f"{value[:3]}****{value[-2:]}" if len(value) > 4 else "****"


# Cập nhật account, kiểm tra bàn giao và thu hồi session trong một transaction.
def update_employee(
    employee_id: Annotated[UUID, Path(alias="employeeId")],
    payload: UpdateEmployeeRequest,
    request: Request,
    principal: Annotated[AuthenticatedPrincipal, Depends(get_global_admin)],
    db: Annotated[Session, Depends(get_db)],
    idempotency_key: Annotated[str | None, Header(alias="Idempotency-Key")] = None,
) -> ApiResponse | JSONResponse:
    settings: Settings = request.app.state.settings
    key_error = _validate_idempotency_key(idempotency_key, settings)
    if key_error is not None:
        return key_error
    key = idempotency_key or ""
    operation = "admin.update_employee"
    started = _command_start(
        db,
        principal.user_id,
        operation,
        key,
        payload.model_dump(mode="json", exclude_unset=True) | {"employeeId": str(employee_id)},
        settings,
    )
    if isinstance(started, JSONResponse):
        db.rollback()
        return started
    if started is not None:
        db.rollback()
        return _replayed_response(started, settings)

    try:
        employee = query_one(db, query.SQL_LOCK_EMPLOYEE, {"employee_id": employee_id})
        if employee is None:
            db.rollback()
            return error_response(
                status_code=404,
                business_code=settings.constants.resource_not_found,
                message="Không tìm thấy nhân viên.",
                settings=settings,
            )
        if (
            "isActive" in payload.model_fields_set
            and payload.isActive != employee["is_active"]
            and payload.reason is None
        ):
            db.rollback()
            return error_response(
                status_code=422,
                business_code=settings.constants.required_field_missing,
                message="Cần có reason khi thay đổi trạng thái tài khoản.",
                errors=[
                    ErrorDetail(
                        field="reason",
                        code=settings.constants.required_field_missing,
                        message="reason bắt buộc khi đổi isActive.",
                    )
                ],
                settings=settings,
            )

        display_name = (
            payload.displayName
            if "displayName" in payload.model_fields_set
            else employee["display_name"]
        )
        username = (
            payload.username if "username" in payload.model_fields_set else employee["username"]
        )
        phone = payload.phone if "phone" in payload.model_fields_set else employee["phone"]
        is_active = (
            payload.isActive if "isActive" in payload.model_fields_set else employee["is_active"]
        )
        if username is None and phone is None:
            db.rollback()
            return error_response(
                status_code=422,
                business_code=settings.constants.required_field_missing,
                message="Nhân viên phải còn ít nhất một định danh đăng nhập.",
                settings=settings,
            )

        changes: dict[str, dict[str, object]] = {}
        previous_values = {
            "displayName": employee["display_name"],
            "username": employee["username"],
            "phone": employee["phone"],
            "isActive": employee["is_active"],
        }
        next_values: dict[str, object] = {
            "displayName": display_name,
            "username": username,
            "phone": phone,
            "isActive": is_active,
        }
        for field_name, next_value in next_values.items():
            previous_value = previous_values[field_name]
            if previous_value != next_value:
                if field_name == "phone":
                    previous_value = _masked_phone(previous_value)
                    next_value = _masked_phone(next_value)
                changes[field_name] = {"oldValue": previous_value, "newValue": next_value}

        if employee["is_active"] and not is_active:
            work = query_many(
                db,
                query.SQL_OUTSTANDING_WORK,
                {"employee_id": employee_id, "role": employee["role"]},
            )
            if work:
                db.rollback()
                errors = [
                    ErrorDetail(
                        field="outstandingWork",
                        code=settings.constants.resource_state_conflict,
                        message=f"{row['resourceType']}:{row['resourceId']}",
                    )
                    for row in work
                ]
                return error_response(
                    status_code=409,
                    business_code=settings.constants.resource_state_conflict,
                    message=(
                        "Cần bàn giao công việc đang phụ trách trước khi vô hiệu hóa nhân viên."
                    ),
                    errors=errors,
                    settings=settings,
                )

        updated = query_one(
            db,
            query.SQL_UPDATE_EMPLOYEE,
            {
                "employee_id": employee_id,
                "display_name": display_name,
                "username": username,
                "phone": phone,
                "is_active": is_active,
            },
        )
        if updated is None:
            raise RuntimeError("Không cập nhật được nhân viên đã khóa.")
        sessions_revoked = 0
        if employee["is_active"] and not is_active:
            result = execute_query(
                db, query.SQL_REVOKE_REFRESH_SESSIONS, {"employee_id": employee_id}
            )
            sessions_revoked = max(0, int(getattr(result, "rowcount", 0) or 0))
        result_data = EmployeeUpdated(**updated, sessionsRevoked=sessions_revoked)
        execute_query(
            db,
            query.SQL_INSERT_EMPLOYEE_AUDIT,
            {
                "actor_id": principal.user_id,
                "employee_id": employee_id,
                "reason": payload.reason,
                "changes": json.dumps(changes, ensure_ascii=False),
            },
        )
        code = settings.constants.success
        _command_complete(
            db,
            principal.user_id,
            operation,
            key,
            started,
            code,
            result_data,
            200,
        )
        db.commit()
        return success_response(business_code=code, data=result_data, settings=settings)
    except (OperationalError, InterfaceError):
        db.rollback()
        return error_response(
            status_code=503,
            business_code=settings.constants.system_unavailable,
            message="Hệ thống tạm thời chưa sẵn sàng.",
            settings=settings,
        )
    except IntegrityError as exc:
        db.rollback()
        constraint = getattr(getattr(exc.orig, "diag", None), "constraint_name", None)
        if constraint in {"ux_user_accounts_username", "ux_user_accounts_phone"}:
            return error_response(
                status_code=409,
                business_code=settings.constants.resource_conflict,
                message="Username hoặc số điện thoại đã được sử dụng.",
                settings=settings,
            )
        raise
    except Exception:
        db.rollback()
        raise
