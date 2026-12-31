"""View điều phối API Admin duyệt hoặc từ chối yêu cầu tự đăng ký khách hàng."""

import json
from datetime import UTC, datetime
from typing import Annotated
from uuid import UUID

from fastapi import Depends, Header, Path, Request
from fastapi.responses import JSONResponse
from sqlalchemy.exc import IntegrityError
from sqlalchemy.orm import Session

from app.core.database import execute_query, get_db, query_one
from app.core.responses import ApiResponse, error_response, success_response
from app.modules.admin import shared
from app.modules.admin.api_ad57_decide_customer_registration import query
from app.modules.admin.api_ad57_decide_customer_registration.models import (
    CustomerRegistrationDecisionRequest,
)
from app.utils.authorization import AuthenticatedPrincipal


# Xử lý quyết định duyệt (tạo tài khoản CUSTOMER + Lead cho Sale) hoặc từ chối đăng ký.
def decide_customer_registration(
    registration_id: Annotated[UUID, Path(alias="registrationId")],
    payload: CustomerRegistrationDecisionRequest,
    request: Request,
    principal: Annotated[AuthenticatedPrincipal, Depends(shared.get_global_admin)],
    db: Annotated[Session, Depends(get_db)],
    idempotency_key: Annotated[str | None, Header(alias="Idempotency-Key")] = None,
) -> ApiResponse | JSONResponse:
    settings = request.app.state.settings
    invalid_key = shared._validate_idempotency_key(idempotency_key, settings)
    if invalid_key is not None:
        return invalid_key
    if idempotency_key is None:
        raise RuntimeError("Thiếu Idempotency-Key sau bước kiểm tra.")

    started = shared._command_start(
        db,
        principal.user_id,
        "admin.decide_customer_registration",
        idempotency_key,
        payload.model_dump(mode="json", by_alias=True) | {"registrationId": str(registration_id)},
        settings,
    )
    if isinstance(started, JSONResponse):
        return started
    if started is not None:
        return shared._replayed_response(started, settings)

    reg = query_one(db, query.LOCK_REGISTRATION, {"registration_id": registration_id})
    if reg is None:
        db.rollback()
        return shared._resource_not_found(settings)
    if reg["status"] != "PENDING":
        db.rollback()
        return shared._resource_state_conflict(settings)

    try:
        if payload.decision == "REJECT":
            reason = (payload.reason or "").strip()
            updated = query_one(
                db,
                query.MARK_REJECTED,
                {
                    "registration_id": registration_id,
                    "reason": reason,
                    "actor_id": principal.user_id,
                },
            )
            if updated is None:
                raise RuntimeError("Không cập nhật được trạng thái từ chối.")
            execute_query(
                db,
                query.INSERT_AUDIT,
                {
                    "actor_id": principal.user_id,
                    "actor_role": principal.role,
                    "action": "CUSTOMER_REGISTRATION_REJECTED",
                    "entity_id": registration_id,
                    "reason": reason,
                    "changes": json.dumps({"status": "REJECTED"}),
                },
            )
            shared._command_complete(
                db,
                principal.user_id,
                "admin.decide_customer_registration",
                idempotency_key,
                started,
                settings.constants.success,
                updated,
                200,
            )
            db.commit()
            return success_response(
                message="Đã từ chối yêu cầu đăng ký.",
                data=updated,
                settings=settings,
            )

        assert payload.sale_id is not None
        sale = query_one(db, query.FIND_ACTIVE_SALE, {"sale_id": payload.sale_id})
        if sale is None:
            db.rollback()
            return error_response(
                status_code=404,
                business_code=settings.constants.resource_not_found,
                message="Không tìm thấy Sale đang hoạt động.",
                settings=settings,
            )
        conflict = query_one(
            db,
            query.FIND_CONFLICT_USER,
            {"username": reg["username"].lower(), "phone": reg["phone"]},
        )
        if conflict is not None:
            db.rollback()
            return error_response(
                status_code=409,
                business_code=settings.constants.resource_conflict,
                message="Tài khoản hoặc số điện thoại này đã tồn tại trong hệ thống.",
                settings=settings,
            )
        account = query_one(
            db,
            query.INSERT_CUSTOMER_ACCOUNT,
            {
                "username": reg["username"].lower(),
                "phone": reg["phone"],
                "full_name": reg["full_name"],
                "password_hash": reg["password_hash"],
            },
        )
        if account is None:
            raise RuntimeError("Không tạo được tài khoản khách hàng.")
        age = max(0, min(120, datetime.now(UTC).year - int(reg["birth_year"])))
        lead = query_one(
            db,
            query.INSERT_LEAD_FOR_SALE,
            {
                "sale_id": payload.sale_id,
                "phone": reg["phone"],
                "full_name": reg["full_name"],
                "age": age,
            },
        )
        if lead is None:
            raise RuntimeError("Không tạo được Lead từ yêu cầu đăng ký.")
        updated = query_one(
            db,
            query.MARK_APPROVED,
            {
                "registration_id": registration_id,
                "sale_id": payload.sale_id,
                "account_id": account["id"],
                "lead_id": lead["id"],
                "reason": (payload.reason or "").strip() or None,
                "actor_id": principal.user_id,
            },
        )
        if updated is None:
            raise RuntimeError("Không cập nhật được trạng thái đã duyệt.")
        updated["assignedSaleName"] = sale["display_name"]
        execute_query(
            db,
            query.INSERT_SALE_NOTIFICATION,
            {
                "sale_id": payload.sale_id,
                "message": (
                    f"Khách hàng {reg['full_name']} ({reg['phone']}) vừa được duyệt đăng ký "
                    "và giao cho bạn chăm sóc."
                ),
                "lead_id": lead["id"],
            },
        )
        execute_query(
            db,
            query.INSERT_AUDIT,
            {
                "actor_id": principal.user_id,
                "actor_role": principal.role,
                "action": "CUSTOMER_REGISTRATION_APPROVED",
                "entity_id": registration_id,
                "reason": (payload.reason or "").strip() or None,
                "changes": json.dumps(
                    {
                        "status": "APPROVED",
                        "saleId": str(payload.sale_id),
                        "accountId": str(account["id"]),
                        "leadId": str(lead["id"]),
                    }
                ),
            },
        )
        shared._command_complete(
            db,
            principal.user_id,
            "admin.decide_customer_registration",
            idempotency_key,
            started,
            settings.constants.success,
            updated,
            200,
        )
        db.commit()
        return success_response(
            message="Đã duyệt đăng ký và phân công Sale chăm sóc.",
            data=updated,
            settings=settings,
        )
    except IntegrityError:
        db.rollback()
        return error_response(
            status_code=409,
            business_code=settings.constants.resource_conflict,
            message="Tài khoản hoặc số điện thoại này đã tồn tại trong hệ thống.",
            settings=settings,
        )
    except Exception:
        db.rollback()
        raise
