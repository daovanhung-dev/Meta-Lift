"""Điều phối API mẫu lắp đặt."""

from fastapi import Request
from fastapi.responses import JSONResponse
from sqlalchemy.exc import IntegrityError

from app.core.responses import ApiResponse, error_response, success_response
from app.modules.admin.installation_templates import (
    DB,
    Admin,
    CreateInstallationTemplateRequest,
    _insert_template,
)
from app.modules.admin.shared import _audit


# Tạo mới một mẫu checklist lắp đặt tùy chỉnh và tùy chọn kích hoạt ngay.
def create_installation_template(
    payload: CreateInstallationTemplateRequest,
    request: Request,
    db: DB,
    admin: Admin,
) -> ApiResponse | JSONResponse:
    settings = request.app.state.settings
    try:
        template = _insert_template(db, payload, admin.user_id)
        _audit(
            db,
            actor_id=admin.user_id,
            action="INSTALLATION_TEMPLATE_CREATED",
            entity_type="INSTALLATION_TEMPLATE",
            entity_id=template["templateId"],
            reason=f"{payload.shaft_type}:{payload.version}",
        )
        db.commit()
        return success_response(
            business_code=settings.constants.created, data=template, settings=settings
        )
    except IntegrityError:
        db.rollback()
        return error_response(
            status_code=409,
            business_code=settings.constants.resource_conflict,
            message="Loại thang và phiên bản mẫu này đã tồn tại.",
            settings=settings,
        )
    except Exception:
        db.rollback()
        raise
