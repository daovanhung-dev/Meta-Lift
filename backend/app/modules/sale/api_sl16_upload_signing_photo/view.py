"""Điều phối API media."""

import hashlib
from datetime import UTC, datetime
from pathlib import Path
from typing import Annotated
from uuid import UUID, uuid4

from fastapi import Depends, File, Form, Header, Request, UploadFile
from fastapi import Path as ApiPath
from fastapi.responses import JSONResponse
from sqlalchemy.exc import IntegrityError
from sqlalchemy.orm import Session

from app.core.database import execute_query, get_db, query_one
from app.core.responses import ApiResponse, error_response, success_response
from app.modules.admin.shared import _command_complete
from app.modules.sale import media_query as sql_queries
from app.modules.sale.api_sl16_upload_signing_photo.models import SigningPhotoMetadata
from app.modules.sale.media import _detect_image_type, _media_not_found, _validate_image_content
from app.modules.sale.shared import _audit_sale, _begin_command
from app.utils.authorization import (
    AuthenticatedPrincipal,
    get_active_sale,
)


# Tải ảnh ký hợp lệ lên filesystem riêng và liên kết nó trong transaction database.
async def upload_signing_photo(
    record_id: Annotated[UUID, ApiPath(alias="recordId")],
    request: Request,
    principal: Annotated[AuthenticatedPrincipal, Depends(get_active_sale)],
    db: Annotated[Session, Depends(get_db)],
    file: Annotated[UploadFile, File()],
    metadata: Annotated[str, Form()],
    idempotency_key: Annotated[str | None, Header(alias="Idempotency-Key")] = None,
) -> ApiResponse | JSONResponse:
    settings = request.app.state.settings
    try:
        parsed_metadata = SigningPhotoMetadata.model_validate_json(metadata)
    except ValueError:
        return error_response(
            status_code=422,
            business_code=settings.constants.sale_signing_photo_invalid,
            message="Metadata ảnh phải chứa capturedAt hợp lệ.",
            settings=settings,
        )
    captured_at = min(parsed_metadata.captured_at.astimezone(UTC), datetime.now(UTC))
    content = await file.read(settings.constants.media_max_upload_bytes + 1)
    if not content:
        return error_response(
            status_code=422,
            business_code=settings.constants.sale_signing_photo_invalid,
            message="Ảnh minh chứng không có dữ liệu.",
            settings=settings,
        )
    if len(content) > settings.constants.media_max_upload_bytes:
        return error_response(
            status_code=413,
            business_code=settings.constants.payload_too_large,
            message="Ảnh phải có dữ liệu và không vượt quá 10 MiB.",
            settings=settings,
        )
    detected_type = _detect_image_type(content)
    if detected_type is None:
        return error_response(
            status_code=415,
            business_code=settings.constants.unsupported_media_type,
            message="Chỉ nhận tệp ảnh JPEG, PNG hoặc WebP hợp lệ.",
            settings=settings,
        )
    if not _validate_image_content(content, detected_type, settings):
        return error_response(
            status_code=422,
            business_code=settings.constants.sale_signing_photo_invalid,
            message="Ảnh không đọc được hoặc kích thước ảnh không hợp lệ.",
            settings=settings,
        )
    file_sha256 = hashlib.sha256(content).hexdigest()
    key, replay = _begin_command(
        db,
        settings,
        principal.user_id,
        "sale.upload_signing_photo",
        idempotency_key,
        {
            "recordId": str(record_id),
            "capturedAt": captured_at.isoformat(),
            "contentType": detected_type,
            "sizeBytes": len(content),
            "sha256": file_sha256,
        },
    )
    if replay is not None:
        return replay
    if key is None:
        raise RuntimeError("Không tạo được idempotency key cho ảnh ký.")
    try:
        record = query_one(
            db,
            sql_queries.SQL_UPLOAD_SIGNING_PHOTO_1,
            {"record_id": record_id, "sale_id": principal.user_id},
        )
        if record is None:
            db.rollback()
            return _media_not_found(settings)
        if record["status"] != "SCHEDULED":
            db.rollback()
            return error_response(
                status_code=409,
                business_code=settings.constants.sale_signing_state_conflict,
                message="Chỉ nhật ký ký đang SCHEDULED mới nhận ảnh.",
                settings=settings,
            )
        media_ref = str(uuid4())
        storage_key = uuid4().hex
        storage_root = Path(settings.media_storage_root)
        storage_root.mkdir(parents=True, exist_ok=True)
        file_path = storage_root / storage_key
        file_path.write_bytes(content)
        photo_id = uuid4()
        try:
            execute_query(
                db,
                sql_queries.SQL_UPLOAD_SIGNING_PHOTO_2,
                {
                    "media_ref": media_ref,
                    "record_id": record_id,
                    "sale_id": principal.user_id,
                    "content_type": detected_type,
                    "size_bytes": len(content),
                    "sha256": file_sha256,
                    "storage_key": storage_key,
                },
            )
            photo = query_one(
                db,
                sql_queries.SQL_UPLOAD_SIGNING_PHOTO_3,
                {
                    "photo_id": photo_id,
                    "record_id": record_id,
                    "media_ref": media_ref,
                    "content_type": detected_type,
                    "size_bytes": len(content),
                    "captured_at": captured_at,
                    "sale_id": principal.user_id,
                },
            )
            if photo is None:
                raise RuntimeError("Không tạo được metadata ảnh ký.")
            _audit_sale(
                db,
                principal.user_id,
                "SIGNING_PHOTO_UPLOADED",
                "CONTRACT_SIGNING_EVIDENCE",
                photo_id,
            )
            _command_complete(
                db,
                principal.user_id,
                "sale.upload_signing_photo",
                key,
                None,
                settings.constants.created,
                photo,
                201,
            )
            db.commit()
            return success_response(
                business_code=settings.constants.created, data=photo, settings=settings
            )
        except Exception:
            db.rollback()
            file_path.unlink(missing_ok=True)
            raise
    except IntegrityError:
        db.rollback()
        return error_response(
            status_code=409,
            business_code=settings.constants.resource_conflict,
            message="Ảnh minh chứng đang có dữ liệu xung đột.",
            settings=settings,
        )
