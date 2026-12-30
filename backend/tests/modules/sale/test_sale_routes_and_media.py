"""Kiểm tra route Sale đầy đủ và các quy tắc bảo vệ media."""

from datetime import UTC, datetime, timedelta
from io import BytesIO

import pytest
from fastapi import FastAPI
from PIL import Image
from pydantic import ValidationError

from app.core.config import Settings
from app.modules.sale.api_sl16_upload_signing_photo.models import SigningPhotoMetadata
from app.modules.sale.media import (
    _detect_image_type,
    _sign_media_url,
    _validate_image_content,
)
from app.modules.sale.shared import CreateConversationRequest


# Đảm bảo 32 API trong Sale contract cùng endpoint media dùng chung đã đăng ký.
def test_sale_contract_routes_are_registered(app: FastAPI) -> None:
    paths = app.openapi()["paths"]
    expected_methods = {
        ("/api/v1/sale/session", "get"),
        ("/api/v1/sale/overview", "get"),
        ("/api/v1/sale/leads", "get"),
        ("/api/v1/sale/leads", "post"),
        ("/api/v1/sale/leads/{leadId}", "get"),
        ("/api/v1/sale/leads/{leadId}", "patch"),
        ("/api/v1/sale/leads/{leadId}/conversations", "get"),
        ("/api/v1/sale/leads/{leadId}/conversations", "post"),
        ("/api/v1/sale/conversations/{conversationId}", "get"),
        ("/api/v1/sale/operations/{operationId}", "get"),
        ("/api/v1/sale/leads/{leadId}/care-evaluations", "get"),
        ("/api/v1/sale/care-evaluations/{evaluationId}", "get"),
        ("/api/v1/sale/leads/{leadId}/insights", "get"),
        ("/api/v1/sale/insights/{insightId}", "get"),
        ("/api/v1/media/{mediaRef}/access", "get"),
        ("/api/v1/sale/signing-records/{recordId}/photos", "post"),
        ("/api/v1/sale/contract-creation-requests", "get"),
        ("/api/v1/sale/contract-creation-requests", "post"),
        ("/api/v1/sale/contract-creation-requests/{requestId}", "get"),
        ("/api/v1/sale/contract-creation-requests/{requestId}/resubmissions", "post"),
        ("/api/v1/sale/signing-records", "get"),
        ("/api/v1/sale/contract-creation-requests/{requestId}/signing-records", "post"),
        ("/api/v1/sale/signing-records/{recordId}", "get"),
        ("/api/v1/sale/signing-records/{recordId}/confirm", "post"),
        ("/api/v1/sale/projects", "get"),
        ("/api/v1/sale/projects/{projectId}", "get"),
        ("/api/v1/sale/projects/{projectId}/customer-links", "post"),
        ("/api/v1/sale/project-requests", "get"),
        ("/api/v1/sale/project-requests", "post"),
        ("/api/v1/sale/project-requests/{requestId}", "get"),
        ("/api/v1/sale/notifications", "get"),
        ("/api/v1/sale/notifications/{notificationId}/read", "post"),
        ("/api/v1/sale/price-books/active", "get"),
        ("/api/v1/sale/leads/{lead_id}/proposals", "post"),
        ("/api/v1/sale/proposals", "get"),
        ("/api/v1/sale/proposals/{proposal_id}", "get"),
        ("/api/v1/sale/proposals/{proposal_id}", "put"),
        ("/api/v1/sale/proposals/{proposal_id}/drawings", "get"),
        ("/api/v1/sale/proposals/{proposal_id}/quotations", "post"),
        ("/api/v1/sale/quotations/{quotation_id}/submit", "post"),
        ("/api/v1/sale/quotations/{quotation_id}/acceptance", "post"),
        ("/api/v1/sale/leads/{leadId}/follow-ups", "get"),
        ("/api/v1/sale/leads/{leadId}/follow-ups", "post"),
        ("/api/v1/sale/follow-ups/{followUpId}", "patch"),
        ("/api/v1/sale/projects/{projectId}/visit-schedules", "get"),
    }
    assert all(method in paths[path] for path, method in expected_methods)
    sale_methods = sum(
        len(
            {method for method in definition if method in {"get", "post", "put", "patch", "delete"}}
        )
        for path, definition in paths.items()
        if path.startswith("/api/v1/sale")
    )
    assert sale_methods == 45


# Nhận dạng định dạng ảnh bằng magic bytes và từ chối MIME giả.
def test_signing_photo_media_type_is_detected_from_bytes() -> None:
    assert _detect_image_type(b"\xff\xd8\xffimage") == "image/jpeg"
    assert _detect_image_type(b"\x89PNG\r\n\x1a\nimage") == "image/png"
    assert _detect_image_type(b"RIFF0000WEBPimage") == "image/webp"
    assert _detect_image_type(b"<html>image/png</html>") is None


# Từ chối tệp giả chỉ có magic bytes và chấp nhận ảnh PNG giải mã được.
def test_signing_photo_content_must_decode_as_a_real_image(settings: Settings) -> None:
    buffer = BytesIO()
    with Image.new("RGB", (2, 2), color="white") as image:
        image.save(buffer, format="PNG")

    assert _validate_image_content(buffer.getvalue(), "image/png", settings)
    assert not _validate_image_content(b"\x89PNG\r\n\x1a\nnot-an-image", "image/png", settings)


# Yêu cầu metadata ảnh ký có UTC offset và không ghi thời điểm tương lai.
def test_signing_photo_metadata_requires_offset_and_rejects_future() -> None:
    with pytest.raises(ValidationError):
        SigningPhotoMetadata.model_validate({"capturedAt": "2026-12-24T12:00:00"})
    future = datetime.now(UTC) + timedelta(minutes=1)
    with pytest.raises(ValidationError):
        SigningPhotoMetadata.model_validate({"capturedAt": future.isoformat()})


# Chấp nhận clock lệch nhỏ của thiết bị và chuẩn hóa thời điểm về clock server.
def test_sale_conversation_normalizes_small_client_clock_skew() -> None:
    slightly_future = datetime.now(UTC) + timedelta(seconds=1)
    payload = CreateConversationRequest.model_validate(
        {
            "kind": "CALL",
            "channel": "PHONE",
            "occurredAt": slightly_future.isoformat(),
            "contentText": "QA synthetic note",
        }
    )

    assert payload.occurred_at <= datetime.now(UTC)
    too_far_future = datetime.now(UTC) + timedelta(seconds=31)
    with pytest.raises(ValidationError):
        CreateConversationRequest.model_validate(
            {
                "kind": "CALL",
                "channel": "PHONE",
                "occurredAt": too_far_future.isoformat(),
                "contentText": "QA synthetic note",
            }
        )


# Ký URL media theo đúng reference và thời hạn để client không sửa được token.
def test_media_url_signature_is_bound_to_reference_and_expiry() -> None:
    expires = 1_800_000_000
    first = _sign_media_url("media-one", expires, "secret-key")

    assert first == _sign_media_url("media-one", expires, "secret-key")
    assert first != _sign_media_url("media-two", expires, "secret-key")
    assert first != _sign_media_url("media-one", expires + 1, "secret-key")
