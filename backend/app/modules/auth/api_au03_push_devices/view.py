"""Điều phối API thiết bị nhận thông báo."""

from typing import Annotated

from fastapi import Depends, Request
from sqlalchemy.orm import Session

from app.core.database import execute_query, get_db
from app.core.responses import ApiResponse, success_response
from app.modules.auth.api_au03_push_devices import query as api_query
from app.modules.auth.push_models import PushDeviceRequest
from app.utils.authorization import AuthenticatedPrincipal, get_active_media_user


# Lưu hoặc chuyển token FCM hiện hành sang tài khoản đã xác thực.
def register_push_device(
    payload: PushDeviceRequest,
    request: Request,
    principal: Annotated[AuthenticatedPrincipal, Depends(get_active_media_user)],
    db: Annotated[Session, Depends(get_db)],
) -> ApiResponse:
    execute_query(
        db,
        api_query.VIEW_REGISTER_PUSH_DEVICE_1,
        {
            "user_id": principal.user_id,
            "token": payload.token,
            "platform": payload.platform,
        },
    )
    db.commit()
    return success_response(
        data={"registered": True},
        message="Thiết bị nhận thông báo đã được đăng ký.",
        settings=request.app.state.settings,
    )
