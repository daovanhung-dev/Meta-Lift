"""Đăng ký các endpoint trao đổi theo hồ sơ."""

from fastapi import APIRouter

from app.modules.chat.api_ch01_invite.view import invite
from app.modules.chat.api_ch02_list_threads.view import threads
from app.modules.chat.api_ch03_get_messages.view import messages
from app.modules.chat.api_ch04_send_message.view import post_message
from app.modules.chat.api_ch05_get_guest_messages.view import guest_messages
from app.modules.chat.api_ch06_send_guest_message.view import guest_send

router = APIRouter(prefix="/chat", tags=["chat"])

router.add_api_route("/leads/{lead_id}/invite", invite, methods=["POST"])
router.add_api_route("/threads", threads, methods=["GET"])
router.add_api_route("/leads/{lead_id}/messages", messages, methods=["GET"])
router.add_api_route("/leads/{lead_id}/messages", post_message, methods=["POST"])
router.add_api_route("/guest", guest_messages, methods=["GET"])
router.add_api_route("/guest", guest_send, methods=["POST"])
