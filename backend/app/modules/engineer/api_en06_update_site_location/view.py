"""View điều phối API 06 Engineer."""

from typing import Annotated
from uuid import UUID

from fastapi import Depends, Header, Path, Request
from fastapi.responses import JSONResponse
from sqlalchemy.orm import Session

from app.core.config import Settings
from app.core.database import execute_query, get_db, query_one
from app.core.responses import ApiResponse, error_response, success_response
from app.core.security.authorization import AuthenticatedPrincipal, get_active_technician
from app.modules.admin.shared import (
    _command_complete,
    _command_start,
    _replayed_response,
    _validate_idempotency_key,
)
from app.modules.engineer.api_en06_update_site_location import query
from app.modules.engineer.api_en06_update_site_location.models import SiteLocationUpdate


# Ghi vị trí mới và bản lịch sử bất biến trong cùng transaction.
def update_site_location(
    project_id: Annotated[UUID, Path(alias="projectId")],
    site_id: Annotated[UUID, Path(alias="siteId")],
    payload: SiteLocationUpdate,
    request: Request,
    principal: Annotated[AuthenticatedPrincipal, Depends(get_active_technician)],
    db: Annotated[Session, Depends(get_db)],
    idempotency_key: Annotated[str | None, Header(alias="Idempotency-Key")] = None,
) -> ApiResponse | JSONResponse:
    settings: Settings = request.app.state.settings
    key_error = _validate_idempotency_key(idempotency_key, settings)
    if key_error:
        return key_error
    operation = "engineer.update_site_location"
    body = payload.model_dump(mode="json") | {
        "projectId": str(project_id),
        "siteId": str(site_id),
    }
    started = _command_start(
        db, principal.user_id, operation, idempotency_key or "", body, settings
    )
    if isinstance(started, JSONResponse):
        db.rollback()
        return started
    if started is not None:
        db.rollback()
        return _replayed_response(started, settings)
    try:
        site = query_one(
            db,
            query.SQL_LOCK_SITE,
            {"project_id": project_id, "site_id": site_id},
        )
        if site is None:
            db.rollback()
            return error_response(status_code=404, settings=settings)
        assignment = query_one(
            db,
            query.SQL_ACTIVE_ASSIGNMENT,
            {"project_id": project_id, "technician_id": principal.user_id},
        )
        if assignment is None:
            db.rollback()
            return error_response(
                status_code=403,
                business_code=settings.constants.admin_scope_denied,
                message="Chỉ Kỹ thuật đang được phân công mới được cập nhật vị trí.",
                settings=settings,
            )
        updated = query_one(
            db,
            query.SQL_UPDATE_SITE,
            {
                "site_id": site_id,
                "project_id": project_id,
                "address": payload.address,
                "latitude": payload.latitude,
                "longitude": payload.longitude,
                "actor_id": principal.user_id,
            },
        )
        if updated is None:
            raise RuntimeError("Không cập nhật được vị trí Site.")
        execute_query(
            db,
            query.SQL_INSERT_HISTORY,
            {
                "site_id": site_id,
                "project_id": project_id,
                "previous_address": site["address"],
                "previous_latitude": site["latitude"],
                "previous_longitude": site["longitude"],
                "new_address": payload.address,
                "new_latitude": payload.latitude,
                "new_longitude": payload.longitude,
                "reason": payload.reason,
                "actor_id": principal.user_id,
            },
        )
        execute_query(
            db,
            query.SQL_AUDIT,
            {
                "actor_id": principal.user_id,
                "site_id": site_id,
                "reason": payload.reason,
                "address": payload.address,
                "latitude": payload.latitude,
                "longitude": payload.longitude,
            },
        )
        _command_complete(
            db,
            principal.user_id,
            operation,
            idempotency_key or "",
            started,
            settings.constants.success,
            updated,
            200,
        )
        db.commit()
        return success_response(data=updated, settings=settings)
    except Exception:
        db.rollback()
        raise
