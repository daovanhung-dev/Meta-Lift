"""Tích hợp gửi thông báo Firebase Cloud Messaging."""

import json
from typing import Any
from urllib.error import HTTPError, URLError
from urllib.request import Request as UrlRequest
from urllib.request import urlopen

from google.auth.transport.requests import Request
from google.oauth2.service_account import Credentials

_FCM_SCOPE = "https://www.googleapis.com/auth/firebase.messaging"


# Biểu diễn token bị Firebase từ chối để vô hiệu hóa đúng thiết bị.
class InvalidFcmToken(Exception):
    """FCM báo token không còn được đăng ký."""


# Tạo payload chỉ chứa metadata an toàn và mở hộp thư theo vai trò.
def build_fcm_payload(row: dict[str, Any], token: str) -> dict[str, Any]:
    data = {
        "role": str(row["role"]),
        "notificationId": str(row["source_notification_id"]),
        "sourceTable": str(row["source_table"]),
    }
    if row.get("reference_type"):
        data["referenceType"] = str(row["reference_type"])
    if row.get("reference_id"):
        data["referenceId"] = str(row["reference_id"])
    return {
        "message": {
            "token": token,
            "notification": {
                "title": "Meta Lift",
                "body": "Bạn có thông báo mới. Mở Meta Lift để xem chi tiết.",
            },
            "data": data,
            "android": {
                "priority": "HIGH",
                "ttl": "86400s",
            },
        }
    }


# Cấp OAuth access token ngắn hạn từ service account JSON trong Settings.
def _fcm_access_token(service_account_json: str) -> tuple[str, str]:
    service_account = json.loads(service_account_json)
    project_id = service_account.get("project_id")
    if not isinstance(project_id, str) or not project_id.strip():
        raise ValueError("Firebase service account thiếu project_id.")
    # google-auth hiện không khai báo type hint cho helper này.
    credentials = Credentials.from_service_account_info(  # type: ignore[no-untyped-call]
        service_account,
        scopes=[_FCM_SCOPE],
    )
    credentials.refresh(Request())
    if not credentials.token:
        raise ValueError("Google OAuth không trả access token.")
    return project_id, credentials.token


# Gửi một notification message tới một thiết bị bằng FCM HTTP v1.
def _send_fcm_message(service_account_json: str, token: str, row: dict[str, Any]) -> None:
    project_id, access_token = _fcm_access_token(service_account_json)
    payload = json.dumps(build_fcm_payload(row, token), separators=(",", ":")).encode()
    request = UrlRequest(
        f"https://fcm.googleapis.com/v1/projects/{project_id}/messages:send",
        data=payload,
        headers={
            "Authorization": f"Bearer {access_token}",
            "Content-Type": "application/json; charset=utf-8",
        },
        method="POST",
    )
    try:
        with urlopen(request, timeout=15) as response:
            if response.status != 200:
                raise RuntimeError("FCM trả response không thành công.")
    except HTTPError as error:
        detail = error.read(8192).decode("utf-8", errors="replace")
        if error.code in {400, 404} and "UNREGISTERED" in detail:
            raise InvalidFcmToken from None
        raise RuntimeError(f"FCM HTTP {error.code}.") from None
    except URLError as error:
        raise RuntimeError("Không kết nối được FCM.") from error
