"""Điều phối API media."""

import hashlib
from pathlib import Path
from typing import Annotated, Literal
from uuid import UUID, uuid4

from fastapi import Depends, File, Form, Request, UploadFile
from fastapi import Path as ApiPath
from fastapi.responses import JSONResponse
from sqlalchemy.orm import Session

from app.core.database import execute_query, get_db, query_one
from app.core.responses import ApiResponse, error_response, success_response
from app.modules.sale import media_query as sql_queries
from app.modules.sale.media import _detect_image_type, _media_not_found, _validate_image_content
from app.utils.authorization import (
    AuthenticatedPrincipal,
    get_active_media_user,
)


# Lưu ảnh minh chứng công việc theo quyền truy cập công trình.
async def upload_workflow_evidence(
    site_id: Annotated[UUID, ApiPath(alias="siteId")],
    request: Request,
    principal: Annotated[AuthenticatedPrincipal, Depends(get_active_media_user)],
    db: Annotated[Session, Depends(get_db)],
    file: Annotated[UploadFile, File()],
    evidence_type: Annotated[
        Literal["DRAWING", "PHOTO", "SIGNATURE", "ZALO", "DOCUMENT"], Form(alias="evidenceType")
    ],
) -> ApiResponse | JSONResponse:
    settings = request.app.state.settings
    access = query_one(
        db,
        sql_queries.SQL_UPLOAD_WORKFLOW_EVIDENCE_1,
        {
            "site": site_id,
            "role": principal.role,
            "scope": principal.admin_scope,
            "actor": principal.user_id,
        },
    )
    if access is None:
        return _media_not_found(settings)
    content = await file.read(settings.constants.media_max_upload_bytes + 1)
    if not content:
        return error_response(
            status_code=422,
            business_code=settings.constants.sale_signing_photo_invalid,
            message="Tệp bằng chứng không có dữ liệu.",
            settings=settings,
        )
    if len(content) > settings.constants.media_max_upload_bytes:
        return error_response(
            status_code=413,
            business_code=settings.constants.payload_too_large,
            message="Tệp bằng chứng vượt quá dung lượng cho phép.",
            settings=settings,
        )
    content_type = _detect_image_type(content)
    if content_type is not None:
        if not _validate_image_content(content, content_type, settings):
            return error_response(
                status_code=422,
                business_code=settings.constants.sale_signing_photo_invalid,
                message="Ảnh bằng chứng không hợp lệ.",
                settings=settings,
            )
    elif content.startswith(b"%PDF-"):
        content_type = "application/pdf"
    else:
        return error_response(
            status_code=415,
            business_code=settings.constants.unsupported_media_type,
            message="Chỉ nhận ảnh JPEG, PNG, WebP hoặc tài liệu PDF.",
            settings=settings,
        )
    media_ref = str(uuid4())
    storage_key = uuid4().hex
    storage_root = Path(settings.media_storage_root)
    storage_root.mkdir(parents=True, exist_ok=True)
    file_path = storage_root / storage_key
    file_path.write_bytes(content)
    try:
        execute_query(
            db,
            sql_queries.SQL_UPLOAD_WORKFLOW_EVIDENCE_2,
            {
                "ref": media_ref,
                "site": site_id,
                "actor": principal.user_id,
                "type": content_type,
                "size": len(content),
                "sha": hashlib.sha256(content).hexdigest(),
                "storage": storage_key,
            },
        )
        evidence = query_one(
            db,
            sql_queries.SQL_UPLOAD_WORKFLOW_EVIDENCE_3,
            {
                "ref": media_ref,
                "site": site_id,
                "type": evidence_type,
                "actor": principal.user_id,
            },
        )
        db.commit()
        if evidence is None:
            raise RuntimeError("Không tạo được hồ sơ bằng chứng công trình.")
        return success_response(data=evidence, settings=settings)
    except Exception:
        db.rollback()
        file_path.unlink(missing_ok=True)
        raise
