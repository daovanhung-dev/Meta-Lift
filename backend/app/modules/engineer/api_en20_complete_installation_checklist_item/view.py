"""Điều phối API nghiệp vụ kỹ thuật."""

import json
from typing import Annotated
from uuid import UUID

from fastapi import Body, Depends, Header, Path, Request
from fastapi.responses import JSONResponse
from sqlalchemy.orm import Session

from app.core.database import get_db, query_many, query_one
from app.core.responses import ApiResponse, error_response, success_response
from app.modules.admin.shared import (
    _command_complete,
)
from app.modules.engineer.api_en20_complete_installation_checklist_item import query
from app.modules.engineer.models import ChecklistItemCompletionRequest
from app.modules.engineer.shared_commands import _active_assignment, _audit_engineer, _begin_command
from app.utils.authorization import AuthenticatedPrincipal, get_active_technician


# Đánh dấu một checklist item đã hoàn tất trong plan được giao, có thể đính kèm ảnh.
def complete_installation_checklist_item(
    milestone_id: Annotated[UUID, Path(alias="milestoneId")],
    item_id: Annotated[UUID, Path(alias="itemId")],
    request: Request,
    principal: Annotated[AuthenticatedPrincipal, Depends(get_active_technician)],
    db: Annotated[Session, Depends(get_db)],
    payload: Annotated[ChecklistItemCompletionRequest | None, Body()] = None,
    idempotency_key: Annotated[str | None, Header(alias="Idempotency-Key")] = None,
) -> ApiResponse | JSONResponse:
    settings = request.app.state.settings
    evidence_refs = payload.evidence_refs if payload is not None else []
    key, replay = _begin_command(
        db,
        settings,
        principal.user_id,
        "engineer.complete_installation_item",
        idempotency_key,
        {
            "milestoneId": str(milestone_id),
            "itemId": str(item_id),
            "evidenceRefs": evidence_refs,
        },
    )
    if replay is not None:
        return replay
    try:
        item = query_one(
            db,
            query.SQL_01,
            {"item_id": item_id, "milestone_id": milestone_id},
        )
        if item is None:
            db.rollback()
            return error_response(status_code=404, settings=settings)
        if _active_assignment(db, item["project_id"], principal.user_id) is None:
            db.rollback()
            return error_response(
                status_code=403,
                business_code=settings.constants.admin_scope_denied,
                settings=settings,
            )
        if item["plan_completed_at"] is not None:
            db.rollback()
            return error_response(
                status_code=409,
                business_code=settings.constants.resource_state_conflict,
                settings=settings,
            )
        if not item["applicable"]:
            db.rollback()
            return error_response(
                status_code=409,
                business_code=settings.constants.resource_state_conflict,
                message="Checklist item không áp dụng cho Project này.",
                settings=settings,
            )
        if evidence_refs:
            found_evidence = query_many(
                db,
                query.SQL_02,
                {"project_id": item["project_id"], "refs": evidence_refs},
            )
            if len({str(row["media_ref"]) for row in found_evidence}) != len(evidence_refs):
                db.rollback()
                return error_response(
                    status_code=422,
                    business_code=settings.constants.invalid_field,
                    message="Ảnh minh chứng không hợp lệ hoặc không thuộc dự án này.",
                    settings=settings,
                )
        completed = query_one(
            db,
            query.SQL_03,
            {
                "item_id": item_id,
                "actor_id": principal.user_id,
                "has_evidence": bool(evidence_refs),
                "evidence_refs": json.dumps(evidence_refs, ensure_ascii=False),
            },
        )
        if completed is None or key is None:
            raise RuntimeError("Không hoàn thành được checklist item.")
        _audit_engineer(
            db,
            principal.user_id,
            "INSTALLATION_CHECKLIST_ITEM_COMPLETED",
            "INSTALLATION_CHECKLIST_ITEM",
            completed["itemId"],
        )
        _command_complete(
            db,
            principal.user_id,
            "engineer.complete_installation_item",
            key,
            None,
            settings.constants.installation_checklist_item_completed,
            completed,
            200,
        )
        db.commit()
        return success_response(
            business_code=settings.constants.installation_checklist_item_completed,
            data=completed,
            settings=settings,
        )
    except Exception:
        db.rollback()
        raise
