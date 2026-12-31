"""Điều phối API mẫu lắp đặt."""

from typing import Any

from fastapi import Request

from app.core.database import query_one
from app.core.responses import ApiResponse, success_response
from app.modules.admin.api_ad58_seed_default_installation_templates import query
from app.modules.admin.installation_templates import (
    DB,
    Admin,
    _default_qt_kt_templates,
    _insert_template,
)
from app.modules.admin.shared import _audit


# Khởi tạo an toàn (idempotent) 2 bộ mẫu chuẩn QT-KT-01 cho thang kính và thang hố gạch.
def seed_default_installation_templates(
    request: Request,
    db: DB,
    admin: Admin,
) -> ApiResponse:
    settings = request.app.state.settings
    results: list[dict[str, Any]] = []
    try:
        for spec in _default_qt_kt_templates():
            existing_active = query_one(
                db,
                query.SQL_01,
                {"shaft_type": spec.shaft_type},
            )
            if existing_active is not None:
                results.append({**existing_active, "seeded": False})
                continue
            existing_same = query_one(
                db,
                query.SQL_02,
                {"shaft_type": spec.shaft_type, "version": spec.version},
            )
            if existing_same is not None:
                activated = query_one(
                    db,
                    query.SQL_03,
                    {"id": existing_same["templateId"]},
                )
                if activated is not None:
                    results.append({**activated, "seeded": False})
                continue
            created = _insert_template(db, spec, admin.user_id)
            _audit(
                db,
                actor_id=admin.user_id,
                action="INSTALLATION_TEMPLATE_SEEDED",
                entity_type="INSTALLATION_TEMPLATE",
                entity_id=created["templateId"],
                reason=f"{spec.shaft_type}:{spec.version}",
            )
            results.append({**created, "seeded": True})
        db.commit()
        return success_response(data=results, settings=settings)
    except Exception:
        db.rollback()
        raise
