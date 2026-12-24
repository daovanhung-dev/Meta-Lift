"""View điều phối API 27 Admin."""

from typing import Annotated
from uuid import UUID

from fastapi import Depends, Header, Path, Request
from fastapi.responses import JSONResponse
from sqlalchemy.exc import IntegrityError
from sqlalchemy.orm import Session

from app.core.config import Settings
from app.core.database import execute_query, get_db, query_one
from app.core.responses import ApiResponse, error_response, success_response
from app.core.security.authorization import AuthenticatedPrincipal
from app.modules.admin.api_ad27_issue_ai_instruction import query
from app.modules.admin.api_ad27_issue_ai_instruction.models import (
    AdminInstructionCommand,
)
from app.modules.admin.shared import (
    _audit,
    _command_complete,
    _command_start,
    _replayed_response,
    _validate_idempotency_key,
    get_global_admin,
)


# Lưu một chỉ thị Admin, chuyển request sang ANSWERED và ghi outbox.
def issue_ai_instruction(
    request_id: Annotated[UUID, Path(alias="requestId")],
    payload: AdminInstructionCommand,
    request: Request,
    principal: Annotated[AuthenticatedPrincipal, Depends(get_global_admin)],
    db: Annotated[Session, Depends(get_db)],
    idempotency_key: Annotated[str | None, Header(alias="Idempotency-Key")] = None,
) -> ApiResponse | JSONResponse:
    settings: Settings = request.app.state.settings
    return _issue_instruction_command(request_id, payload, db, principal, idempotency_key, settings)


# Tạo instruction và hàng outbox bền vững trong cùng transaction.
def _issue_instruction_command(
    request_id: UUID,
    payload: AdminInstructionCommand,
    db: Session,
    principal: AuthenticatedPrincipal,
    idempotency_key: str | None,
    settings: Settings,
) -> ApiResponse | JSONResponse:
    if not payload.content.strip():
        return error_response(
            status_code=422,
            business_code=settings.constants.ai_instruction_empty,
            message="Nội dung chỉ thị không được để trống.",
            settings=settings,
        )
    key_error = _validate_idempotency_key(idempotency_key, settings)
    if key_error:
        return key_error
    operation = "admin.ai_instruction"
    started = _command_start(
        db,
        principal.user_id,
        operation,
        idempotency_key or "",
        payload.model_dump(mode="json") | {"requestId": str(request_id)},
        settings,
    )
    if isinstance(started, JSONResponse):
        db.rollback()
        return started
    if started is not None:
        db.rollback()
        return _replayed_response(started, settings)
    try:
        instruction_request = query_one(
            db,
            query.SQL_001,
            {"id": request_id},
        )
        if instruction_request is None:
            db.rollback()
            return error_response(
                status_code=404,
                business_code=settings.constants.ai_request_not_found,
                message="Không tìm thấy yêu cầu chỉ thị AI.",
                settings=settings,
            )
        if instruction_request["status"] != "WAITING":
            db.rollback()
            return error_response(
                status_code=409,
                business_code=settings.constants.ai_request_not_waiting,
                message="Yêu cầu AI đã được trả lời hoặc không còn chờ.",
                settings=settings,
            )
        instruction = query_one(
            db,
            query.SQL_002,
            {
                "request_id": request_id,
                "content": payload.content,
                "issued_by": principal.user_id,
            },
        )
        if instruction is None:
            raise RuntimeError("Không tạo được chỉ thị Admin.")
        execute_query(
            db,
            query.SQL_003,
            {"id": request_id},
        )
        execute_query(
            db,
            query.SQL_004,
            {"id": instruction["instructionId"]},
        )
        execute_query(
            db,
            query.SQL_005,
            {"id": instruction["instructionId"]},
        )
        _audit(
            db,
            actor_id=principal.user_id,
            action="AI_INSTRUCTION_ISSUED",
            entity_type="ADMIN_INSTRUCTION",
            entity_id=instruction["instructionId"],
        )
        code = settings.constants.ai_instruction_created
        _command_complete(
            db,
            principal.user_id,
            operation,
            idempotency_key or "",
            started,
            code,
            instruction,
            201,
        )
        db.commit()
        return success_response(business_code=code, data=instruction, settings=settings)
    except IntegrityError:
        db.rollback()
        return error_response(
            status_code=409,
            business_code=settings.constants.ai_request_not_waiting,
            message="Yêu cầu AI đã có chỉ thị được lưu.",
            settings=settings,
        )
    except Exception:
        db.rollback()
        raise
