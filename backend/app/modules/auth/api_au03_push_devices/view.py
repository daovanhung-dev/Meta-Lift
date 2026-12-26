from typing import Annotated

from fastapi import APIRouter, Depends, Request
from sqlalchemy.orm import Session

from app.core.database import execute_query, get_db
from app.core.responses import ApiResponse, success_response
from app.core.security.authorization import AuthenticatedPrincipal, get_active_media_user
from app.modules.auth.api_au03_push_devices.models import PushDeviceRequest

router = APIRouter(prefix="/auth/push-devices", tags=["auth"])


# Lưu hoặc chuyển token FCM hiện hành sang tài khoản đã xác thực.
@router.post("")
def register_push_device(
    payload: PushDeviceRequest,
    request: Request,
    principal: Annotated[AuthenticatedPrincipal, Depends(get_active_media_user)],
    db: Annotated[Session, Depends(get_db)],
) -> ApiResponse:
    execute_query(
        db,
        """INSERT INTO metalift.push_devices(user_id,token,platform,is_active,last_seen_at)
           VALUES (:user_id,:token,:platform,true,clock_timestamp())
           ON CONFLICT(token) DO UPDATE SET user_id=excluded.user_id,
           platform=excluded.platform,is_active=true,last_seen_at=clock_timestamp()""",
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


# Hủy liên kết token của thiết bị khỏi đúng tài khoản đang đăng nhập.
@router.delete("")
def unregister_push_device(
    payload: PushDeviceRequest,
    request: Request,
    principal: Annotated[AuthenticatedPrincipal, Depends(get_active_media_user)],
    db: Annotated[Session, Depends(get_db)],
) -> ApiResponse:
    execute_query(
        db,
        """DELETE FROM metalift.push_devices
           WHERE user_id=:user_id AND token=:token""",
        {"user_id": principal.user_id, "token": payload.token},
    )
    db.commit()
    return success_response(
        data={"registered": False},
        message="Thiết bị đã được gỡ khỏi tài khoản.",
        settings=request.app.state.settings,
    )
