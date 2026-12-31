"""Điều phối API mẫu lắp đặt."""

from typing import Annotated
from uuid import UUID

from fastapi import Path, Request
from fastapi.responses import JSONResponse

from app.core.database import execute_query, query_one
from app.core.responses import ApiResponse, error_response, success_response
from app.modules.admin.api_ad59_activate_installation_template import query
from app.modules.admin.installation_templates import (
    DB,
    Admin,
)
from app.modules.admin.shared import _audit


# Kích hoạt một mẫu checklist lắp đặt và đưa bản ACTIVE cũ cùng loại thang về RETIRED.
def activate_installation_template(
    template_id: Annotated[UUID, Path(alias="templateId")],
    request: Request,
    db: DB,
    admin: Admin,
) -> ApiResponse | JSONResponse:
    settings = request.app.state.settings
    try:
        target = query_one(
            db,
            query.SQL_01,
            {"id": template_id},
        )
        if target is None:
            db.rollback()
            return error_response(
                status_code=404,
                business_code=settings.constants.resource_not_found,
                message="Không tìm thấy mẫu checklist lắp đặt.",
                settings=settings,
            )
        execute_query(
            db,
            query.SQL_02,
            {"shaft_type": target["shaft_type"], "id": template_id},
        )
        updated = query_one(
            db,
            query.SQL_03,
            {"id": template_id},
        )
        _audit(
            db,
            actor_id=admin.user_id,
            action="INSTALLATION_TEMPLATE_ACTIVATED",
            entity_type="INSTALLATION_TEMPLATE",
            entity_id=template_id,
            reason=f"{target['shaft_type']}:{target['version']}",
        )
        db.commit()
        return success_response(data=updated, settings=settings)
    except Exception:
        db.rollback()
        raise
