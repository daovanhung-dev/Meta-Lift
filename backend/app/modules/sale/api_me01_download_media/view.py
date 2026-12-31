"""Điều phối API media."""

import hmac
import time
from pathlib import Path
from typing import Annotated

from fastapi import Depends, Request
from fastapi import Path as ApiPath
from fastapi.responses import FileResponse, JSONResponse, Response
from sqlalchemy.orm import Session

from app.core.database import get_db, query_one
from app.modules.sale import media_query as sql_queries
from app.modules.sale.media import _media_not_found, _sign_media_url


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
        sql_queries.SQL_DOWNLOAD_MEDIA_1,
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
