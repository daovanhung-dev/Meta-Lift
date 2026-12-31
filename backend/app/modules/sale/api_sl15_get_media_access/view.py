"""Điều phối API media."""

import time
from datetime import UTC, datetime
from typing import Annotated
from urllib.parse import urlencode

from fastapi import Depends, Request
from fastapi import Path as ApiPath
from fastapi.responses import JSONResponse
from sqlalchemy.orm import Session

from app.core.database import get_db, query_one
from app.core.responses import ApiResponse, success_response
from app.modules.sale import media_query as sql_queries
from app.modules.sale.media import _media_not_found, _sign_media_url
from app.utils.authorization import (
    AuthenticatedPrincipal,
    get_active_media_user,
)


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
        sql_queries.SQL_GET_MEDIA_ACCESS_1,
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
