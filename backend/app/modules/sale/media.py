"""Media API dùng chung cho Sale, Admin, Kỹ thuật và Khách hàng."""

import hashlib
import hmac
import time
from datetime import UTC, datetime
from io import BytesIO
from pathlib import Path
from typing import Annotated, Literal
from urllib.parse import urlencode
from uuid import UUID, uuid4

from fastapi import APIRouter, Depends, File, Form, Header, Request, UploadFile
from fastapi import Path as ApiPath
from fastapi.responses import FileResponse, JSONResponse, Response
from PIL import Image
from sqlalchemy.exc import IntegrityError
from sqlalchemy.orm import Session

from app.core.config import Settings
from app.core.database import execute_query, get_db, query_one
from app.core.responses import ApiResponse, error_response, success_response
from app.core.security.authorization import (
    AuthenticatedPrincipal,
    get_active_media_user,
    get_active_sale,
)
from app.modules.admin.shared import _command_complete
from app.modules.sale.api_sl16_upload_signing_photo.models import SigningPhotoMetadata
from app.modules.sale.shared import _audit_sale, _begin_command

media_router = APIRouter(prefix="/media", tags=["media"])


# Cấp URL có hạn cho media mà caller được phép xem theo quyền resource cha.
def get_media_access(
    media_ref: Annotated[str, ApiPath(alias="mediaRef", min_length=1, max_length=512)],
    request: Request,
    principal: Annotated[AuthenticatedPrincipal, Depends(get_active_media_user)],
    db: Annotated[Session, Depends(get_db)],
) -> ApiResponse | JSONResponse:
    settings = request.app.state.settings
    asset = query_one(
        db,
        """SELECT a.media_ref AS \"mediaRef\", a.content_type AS \"contentType\",
          a.size_bytes AS \"sizeBytes\", a.owner_user_id AS \"ownerUserId\",
          a.parent_type AS \"parentType\", a.parent_id AS \"parentId\"
          FROM metalift.media_assets a WHERE a.media_ref = :media_ref
          AND (
            (CAST(:role AS TEXT) = 'SALE' AND (
              a.owner_user_id = :user_id
              OR (a.parent_type = 'SITE_WORKFLOW' AND EXISTS (
                SELECT 1 FROM metalift.site_workflows w
                JOIN metalift.projects p ON p.id = w.project_id
                WHERE w.site_id = a.parent_id AND p.sale_id = :user_id))))
            OR (CAST(:role AS TEXT) = 'ADMIN' AND (
              CAST(:admin_scope AS TEXT) = 'GLOBAL'
              OR a.owner_user_id = ANY(CAST(:managed_sale_ids AS UUID[]))
              OR (a.parent_type = 'SITE_WORKFLOW' AND EXISTS (
                SELECT 1 FROM metalift.site_workflows w
                JOIN metalift.projects p ON p.id = w.project_id
                WHERE w.site_id = a.parent_id
                  AND p.sale_id = ANY(CAST(:managed_sale_ids AS UUID[]))))))
            OR (CAST(:role AS TEXT) = 'TECHNICIAN' AND (
              (a.parent_type = 'TECHNICAL_CONTACT' AND EXISTS (
                SELECT 1 FROM metalift.technical_contacts tc
                WHERE tc.id = a.parent_id AND tc.technician_id = :user_id))
              OR EXISTS (
                SELECT 1 FROM metalift.projects p
                JOIN metalift.technical_assignments ta ON ta.project_id = p.id
                  AND ta.technician_id = :user_id AND ta.status = 'ACTIVE'
                WHERE (a.parent_type = 'PROJECT' AND p.id = a.parent_id)
                   OR (a.parent_type = 'CONTRACT_SIGNING_RECORD' AND p.id = (
                     SELECT c.project_id FROM metalift.contract_signing_records sr
                     JOIN metalift.contracts c ON c.id = sr.contract_id
                     WHERE sr.id = a.parent_id))
                   OR (a.parent_type = 'LEAD' AND EXISTS (
                     SELECT 1 FROM metalift.contracts c
                     WHERE c.lead_id = a.parent_id AND c.project_id = p.id))
                   OR (a.parent_type = 'LEAD_COMMUNICATION' AND EXISTS (
                     SELECT 1 FROM metalift.lead_communications lc
                     JOIN metalift.contracts c ON c.lead_id = lc.lead_id
                     WHERE lc.id = a.parent_id AND c.project_id = p.id))
              OR (a.parent_type = 'SITE_WORKFLOW' AND EXISTS (
                SELECT 1 FROM metalift.site_workflows w
                WHERE w.site_id = a.parent_id AND w.technician_id = :user_id))))
            OR (CAST(:role AS TEXT) = 'CUSTOMER' AND (
              (a.parent_type = 'TECHNICAL_CONTACT' AND EXISTS (
                SELECT 1 FROM metalift.technical_contacts tc
                WHERE tc.id = a.parent_id AND tc.customer_account_id = :user_id))
              OR EXISTS (
                SELECT 1 FROM metalift.projects p
                JOIN metalift.project_customer_links pcl ON pcl.project_id = p.id
                  AND pcl.customer_account_id = :user_id
                WHERE (a.parent_type = 'PROJECT' AND p.id = a.parent_id)
                   OR (a.parent_type = 'CONTRACT_SIGNING_RECORD' AND p.id = (
                     SELECT c.project_id FROM metalift.contract_signing_records sr
                     JOIN metalift.contracts c ON c.id = sr.contract_id
                     WHERE sr.id = a.parent_id))
                   OR (a.parent_type = 'LEAD' AND EXISTS (
                     SELECT 1 FROM metalift.contracts c
                     WHERE c.lead_id = a.parent_id AND c.project_id = p.id))
                   OR (a.parent_type = 'LEAD_COMMUNICATION' AND EXISTS (
                     SELECT 1 FROM metalift.lead_communications lc
                     JOIN metalift.contracts c ON c.lead_id = lc.lead_id
                     WHERE lc.id = a.parent_id AND c.project_id = p.id))
              OR (a.parent_type = 'SITE_WORKFLOW' AND EXISTS (
                SELECT 1 FROM metalift.site_workflows w
                JOIN metalift.project_customer_links pcl ON pcl.project_id = w.project_id
                WHERE w.site_id = a.parent_id AND pcl.customer_account_id = :user_id))))
            OR EXISTS (
              SELECT 1 FROM metalift.staff_responsibilities sr
              WHERE sr.user_id = :user_id AND sr.revoked_at IS NULL
                AND sr.responsibility IN (
                  'TECHNICAL_MANAGER','ACCOUNTING','MATERIALS','MAINTENANCE'))
          )""",
        {
            "media_ref": media_ref,
            "role": principal.role,
            "user_id": principal.user_id,
            "admin_scope": principal.admin_scope,
            "managed_sale_ids": list(principal.managed_sale_ids),
        },
    )
    if asset is None:
        return _media_not_found(settings)
    expires_epoch = int(time.time()) + 300
    signature = _sign_media_url(
        media_ref, expires_epoch, settings.refresh_token_pepper.get_secret_value()
    )
    base_url = settings.media_public_base_url.rstrip("/")
    download_url = (
        f"{base_url}/api/v1/media/{media_ref}/download?"
        f"{urlencode({'expires': expires_epoch, 'signature': signature})}"
    )
    expires_at = datetime.fromtimestamp(expires_epoch, UTC)
    return success_response(
        data={
            "mediaRef": media_ref,
            "contentType": asset["contentType"],
            "sizeBytes": asset["sizeBytes"],
            "downloadUrl": download_url,
            "expiresAt": expires_at,
        },
        settings=settings,
    )


# Xác minh chữ ký tạm thời và chỉ trả media file có khóa lưu trữ nội bộ hợp lệ.
def download_media(
    media_ref: Annotated[str, ApiPath(alias="mediaRef", min_length=1, max_length=512)],
    request: Request,
    expires: int,
    signature: str,
    db: Annotated[Session, Depends(get_db)],
) -> Response | JSONResponse:
    settings = request.app.state.settings
    expected = _sign_media_url(media_ref, expires, settings.refresh_token_pepper.get_secret_value())
    if expires < int(time.time()) or not hmac.compare_digest(expected, signature):
        return _media_not_found(settings)
    asset = query_one(
        db,
        "SELECT content_type, storage_key, inline_content FROM metalift.media_assets "
        "WHERE media_ref = :media_ref",
        {"media_ref": media_ref},
    )
    if asset is None:
        return _media_not_found(settings)
    if asset["inline_content"] is not None:
        return Response(
            content=asset["inline_content"],
            media_type=asset["content_type"],
            headers={"Cache-Control": "private, no-store", "X-Content-Type-Options": "nosniff"},
        )
    storage_key = asset["storage_key"]
    if not isinstance(storage_key, str) or not storage_key.isalnum():
        return _media_not_found(settings)
    path = Path(settings.media_storage_root) / storage_key
    if not path.is_file():
        return _media_not_found(settings)
    return FileResponse(
        path,
        media_type=asset["content_type"],
        headers={"Cache-Control": "private, no-store", "X-Content-Type-Options": "nosniff"},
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
            """SELECT sr.id, sr.status FROM metalift.contract_signing_records sr
               JOIN metalift.contracts c ON c.id = sr.contract_id
               WHERE sr.id = :record_id AND c.sale_id = :sale_id FOR UPDATE OF sr""",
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
                """INSERT INTO metalift.media_assets
                   (media_ref, parent_type, parent_id, owner_user_id, content_type,
                    size_bytes, sha256, storage_key, created_by)
                   VALUES (:media_ref, 'CONTRACT_SIGNING_RECORD', :record_id, :sale_id,
                           :content_type, :size_bytes, :sha256, :storage_key, :sale_id)""",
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
                """INSERT INTO metalift.contract_signing_evidence
                   (id, signing_record_id, media_ref, content_type, size_bytes,
                    captured_at, created_by)
                   VALUES (:photo_id, :record_id, :media_ref, :content_type, :size_bytes,
                           :captured_at, :sale_id)
                   RETURNING id AS \"photoId\", signing_record_id AS \"recordId\",
                     media_ref AS \"mediaRef\", content_type AS \"contentType\",
                     size_bytes AS \"sizeBytes\", captured_at AS \"capturedAt\",
                     uploaded_at AS \"uploadedAt\"""",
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


@media_router.post("/sites/{siteId}/workflow-evidence", response_model=ApiResponse, status_code=201)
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
        """SELECT w.project_id,p.sale_id,p.customer_id,w.technician_id
           FROM metalift.site_workflows w JOIN metalift.projects p ON p.id=w.project_id
           WHERE w.site_id=:site AND (
             (CAST(:role AS TEXT)='ADMIN' AND CAST(:scope AS TEXT)='GLOBAL')
             OR (CAST(:role AS TEXT)='SALE' AND p.sale_id=:actor)
             OR (CAST(:role AS TEXT)='TECHNICIAN' AND w.technician_id=:actor)
             OR (CAST(:role AS TEXT)='CUSTOMER' AND EXISTS (
               SELECT 1 FROM metalift.project_customer_links pcl
               WHERE pcl.project_id=p.id AND pcl.customer_account_id=:actor))
             OR EXISTS (SELECT 1 FROM metalift.staff_responsibilities sr
               WHERE sr.user_id=:actor AND sr.revoked_at IS NULL))""",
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
            """INSERT INTO metalift.media_assets
               (media_ref,parent_type,parent_id,owner_user_id,content_type,size_bytes,sha256,
                storage_key,created_by)
               VALUES (:ref,'SITE_WORKFLOW',:site,:actor,:type,:size,:sha,:storage,:actor)""",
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
            """INSERT INTO metalift.site_workflow_evidence
               (media_ref,site_id,evidence_type,uploaded_by)
               VALUES (:ref,:site,:type,:actor)
               RETURNING media_ref AS "mediaRef",site_id AS "siteId",
                 evidence_type AS "evidenceType",
                 uploaded_at AS "uploadedAt" """,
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


# Ký mediaRef và thời điểm hết hạn bằng khóa riêng của dịch vụ.
def _sign_media_url(media_ref: str, expires: int, secret: str) -> str:
    message = f"metalift-media-v1:{media_ref}:{expires}".encode()
    return hmac.new(secret.encode("utf-8"), message, hashlib.sha256).hexdigest()


# Trả lỗi không tìm thấy media mà không tiết lộ parent resource.
def _media_not_found(settings: Settings) -> JSONResponse:
    return error_response(
        status_code=404,
        business_code=settings.constants.resource_not_found,
        message="Không tìm thấy tài nguyên.",
        settings=settings,
    )


# Nhận diện định dạng ảnh từ chữ ký byte thay vì tin MIME do client khai báo.
def _detect_image_type(content: bytes) -> str | None:
    if content.startswith(b"\xff\xd8\xff"):
        return "image/jpeg"
    if content.startswith(b"\x89PNG\r\n\x1a\n"):
        return "image/png"
    if len(content) >= 12 and content[:4] == b"RIFF" and content[8:12] == b"WEBP":
        return "image/webp"
    return None


# Kiểm tra ảnh thực sự giải mã được và giới hạn bộ nhớ từ kích thước pixel.
def _validate_image_content(content: bytes, content_type: str, settings: Settings) -> bool:
    try:
        with Image.open(BytesIO(content)) as image:
            if (
                image.format is None
                or Image.MIME.get(image.format) != content_type
                or image.width <= 0
                or image.height <= 0
                or image.width * image.height > settings.constants.media_max_image_pixels
            ):
                return False
            image.verify()
        with Image.open(BytesIO(content)) as image:
            if image.format is None or Image.MIME.get(image.format) != content_type:
                return False
            image.load()
        return True
    except (Image.DecompressionBombError, OSError, SyntaxError, ValueError):
        return False


media_router.add_api_route(
    "/{mediaRef}/access",
    get_media_access,
    methods=["GET"],
    response_model=ApiResponse,
    status_code=200,
)
media_router.add_api_route(
    "/{mediaRef}/download",
    download_media,
    methods=["GET"],
    response_model=None,
    status_code=200,
)
