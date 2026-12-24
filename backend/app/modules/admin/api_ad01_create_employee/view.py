"""Điều phối tạo account nhân viên và lưu audit/idempotency."""

import hashlib
import hmac
import json
from uuid import UUID

from fastapi.encoders import jsonable_encoder
from fastapi.responses import JSONResponse
from sqlalchemy.exc import IntegrityError, InterfaceError, OperationalError
from sqlalchemy.orm import Session

from app.core.config import Settings
from app.core.responses import ApiResponse, ErrorDetail, error_response, success_response
from app.core.security.password import hash_password
from app.modules.admin.api_ad01_create_employee import query
from app.modules.admin.api_ad01_create_employee.models import (
    CreateEmployeeRequest,
    EmployeeCreated,
)


# Tạo nhân viên theo quyền Admin và commit account/audit/idempotency atomically.
def create_employee(
    request: CreateEmployeeRequest,
    db: Session,
    *,
    actor_id: UUID,
    actor_role: str,
    idempotency_key: str,
    settings: Settings,
) -> ApiResponse | JSONResponse:
    constants = settings.constants
    operation = "admin.create_employee"
    request_hash = _request_fingerprint(request, settings)
    try:
        record = query.reserve_idempotency(
            db,
            actor_id=actor_id,
            operation=operation,
            idempotency_key=idempotency_key,
            request_hash=request_hash,
            ttl_hours=constants.idempotency_ttl_hours,
        )
        if not record["is_new"]:
            if not hmac.compare_digest(record["request_hash"], request_hash):
                db.rollback()
                return error_response(
                    status_code=409,
                    business_code=constants.idempotency_conflict,
                    message="Idempotency-Key đã được dùng với request khác.",
                    settings=settings,
                )
            if record["response_data"] is None or record["response_status"] != 201:
                raise RuntimeError("Completed idempotency result is missing.")
            db.rollback()
            return success_response(
                business_code=constants.created,
                message="Nhân viên đã được tạo.",
                data=record["response_data"],
                settings=settings,
            )

        try:
            employee = query.insert_employee(
                db,
                username=request.username,
                phone=request.phone,
                display_name=request.displayName,
                role=request.role,
                password_hash=hash_password(request.password.get_secret_value()),
            )
        except IntegrityError as exc:
            db.rollback()
            diagnostics = getattr(exc.orig, "diag", None)
            constraint_name = getattr(diagnostics, "constraint_name", None)
            if constraint_name not in {
                "ux_user_accounts_username",
                "ux_user_accounts_phone",
            }:
                raise
            return error_response(
                status_code=409,
                business_code=constants.resource_conflict,
                message="Username hoặc số điện thoại đã được sử dụng.",
                errors=[
                    ErrorDetail(
                        field=None,
                        code=constants.resource_conflict,
                        message="Định danh đăng nhập phải là duy nhất.",
                    )
                ],
                settings=settings,
            )

        employee_data = EmployeeCreated(
            employeeId=employee["id"],
            displayName=employee["display_name"],
            role=employee["role"],
            username=employee["username"],
            phone=employee["phone"],
            isActive=employee["is_active"],
            createdAt=employee["created_at"],
        )
        query.insert_audit_event(
            db,
            actor_id=actor_id,
            actor_role=actor_role,
            entity_id=employee_data.employeeId,
        )
        response_data = jsonable_encoder(employee_data)
        query.complete_idempotency(
            db,
            actor_id=actor_id,
            operation=operation,
            idempotency_key=idempotency_key,
            request_hash=request_hash,
            response_status=201,
            response_data=response_data,
        )
        db.commit()
        return success_response(
            business_code=constants.created,
            message="Đã tạo nhân viên.",
            data=employee_data,
            settings=settings,
        )
    except (OperationalError, InterfaceError):
        db.rollback()
        return error_response(
            status_code=503,
            business_code=constants.system_unavailable,
            message="Hệ thống tạm thời chưa sẵn sàng.",
            settings=settings,
        )
    except Exception:
        db.rollback()
        raise


# Tạo fingerprint có khóa để không lưu mật khẩu rõ trong bảng idempotency.
def _request_fingerprint(request: CreateEmployeeRequest, settings: Settings) -> str:
    canonical_payload = json.dumps(
        {
            "displayName": request.displayName,
            "username": request.username,
            "phone": request.phone,
            "role": request.role,
            "password": request.password.get_secret_value(),
        },
        ensure_ascii=False,
        sort_keys=True,
        separators=(",", ":"),
    ).encode("utf-8")
    pepper = settings.refresh_token_pepper.get_secret_value().encode("utf-8")
    purpose_key = hmac.new(
        pepper,
        b"metalift-idempotency:admin.create_employee:v1",
        hashlib.sha256,
    ).digest()
    return hmac.new(purpose_key, canonical_payload, hashlib.sha256).hexdigest()
