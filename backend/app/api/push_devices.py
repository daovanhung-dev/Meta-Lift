"""Đăng ký API thiết bị nhận thông báo."""

from fastapi import APIRouter

from app.modules.auth.api_au03_push_devices.view import register_push_device
from app.modules.auth.api_au08_unregister_push_device.view import unregister_push_device

router = APIRouter(prefix="/auth/push-devices", tags=["auth"])
router.add_api_route("", register_push_device, methods=["POST"])
router.add_api_route("", unregister_push_device, methods=["DELETE"])
