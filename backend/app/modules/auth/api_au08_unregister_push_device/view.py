"""Điều phối API thiết bị nhận thông báo."""

from typing import Annotated

from fastapi import Depends, Request
from sqlalchemy.orm import Session

from app.core.database import execute_query, get_db
from app.core.responses import ApiResponse, success_response
from app.modules.auth.api_au08_unregister_push_device import query as api_query
from app.modules.auth.push_models import PushDeviceRequest
from app.utils.authorization import AuthenticatedPrincipal, get_active_media_user


# Hủy liên kết token của thiết bị khỏi đúng tài khoản đang đăng nhập.
def unregister_push_device(
    payload: PushDeviceRequest,
    request: Request,
    principal: Annotated[AuthenticatedPrincipal, Depends(get_active_media_user)],
    db: Annotated[Session, Depends(get_db)],
) -> ApiResponse:
    execute_query(
        db,
        api_query.VIEW_UNREGISTER_PUSH_DEVICE_1,
        {"user_id": principal.user_id, "token": payload.token},
    )
    db.commit()
    return success_response(
        data={"registered": False},
        message="Thiết bị đã được gỡ khỏi tài khoản.",
        settings=request.app.state.settings,
    )
