from typing import Annotated
from uuid import UUID

from fastapi import Depends, Header, Request
from fastapi.responses import JSONResponse
from pydantic import ValidationError
from sqlalchemy.orm import Session

from app.core.database import get_db
from app.core.responses import ApiResponse, success_response
from app.core.security.authorization import AuthenticatedPrincipal, get_active_admin
from app.modules.admin import shared
from app.modules.admin.api_ad54_bulk_create_leads import query
from app.modules.admin.api_ad54_bulk_create_leads.models import BulkLeadImportRequest
from app.modules.admin.shared import _replayed_response
from app.modules.sale.shared import CreateLeadRequest


# Tạo các Lead hợp lệ chưa phân công và trả kết quả cho từng dòng nhập.
def bulk_create_leads(
    payload: BulkLeadImportRequest,
    request: Request,
    principal: Annotated[AuthenticatedPrincipal, Depends(get_active_admin)],
    db: Annotated[Session, Depends(get_db)],
    idempotency_key: Annotated[str | None, Header(alias="Idempotency-Key")] = None,
) -> ApiResponse | JSONResponse:
    settings = request.app.state.settings
    invalid_key = shared._validate_idempotency_key(idempotency_key, settings)
    if invalid_key is not None:
        return invalid_key
    if idempotency_key is None:
        raise RuntimeError("Thiếu khóa sau kiểm tra.")
    started = shared._command_start(
        db,
        principal.user_id,
        "admin.bulk_create_leads",
        idempotency_key,
        {"rows": payload.rows},
        settings,
    )
    if isinstance(started, JSONResponse):
        return started
    if started is not None:
        return _replayed_response(started, settings)

    results: list[dict[str, object]] = []
    batch_phones: set[str] = set()
    for row_number, raw_row in enumerate(payload.rows, start=1):
        try:
            lead = CreateLeadRequest.model_validate(raw_row)
        except ValidationError as error:
            results.append(
                {
                    "rowNumber": row_number,
                    "status": "INVALID",
                    "message": error.errors()[0]["msg"],
                }
            )
            continue
        if lead.phone in batch_phones or query.find_lead_by_phone(db, lead.phone) is not None:
            results.append(
                {
                    "rowNumber": row_number,
                    "status": "DUPLICATE",
                    "message": "Số điện thoại đã có trong hệ thống.",
                }
            )
            continue
        batch_phones.add(lead.phone)
        created = query.insert_unassigned_lead(
            db,
            {
                "phone": lead.phone,
                "full_name": lead.full_name,
                "age": lead.age,
                "address": lead.address,
                "objective": lead.objective,
                "potential": lead.initial_potential,
            },
        )
        if not created.get("leadId"):
            raise RuntimeError("Không tạo được Lead từ dòng hợp lệ.")
        query.insert_audit(
            db,
            actor_id=principal.user_id,
            actor_role=principal.role,
            lead_id=UUID(str(created["leadId"])),
            row=row_number,
        )
        results.append({"rowNumber": row_number, "status": "CREATED", **created})

    data = {
        "createdCount": sum(result["status"] == "CREATED" for result in results),
        "duplicateCount": sum(result["status"] == "DUPLICATE" for result in results),
        "invalidCount": sum(result["status"] == "INVALID" for result in results),
        "results": results,
    }
    shared._command_complete(
        db,
        principal.user_id,
        "admin.bulk_create_leads",
        idempotency_key,
        started,
        settings.constants.success,
        data,
        200,
    )
    db.commit()
    return success_response(data=data, settings=settings)
