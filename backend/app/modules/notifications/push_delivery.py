"""Gửi Android push qua Firebase Cloud Messaging và outbox bền vững."""

import json
from typing import Any
from urllib.error import HTTPError, URLError
from urllib.request import Request as UrlRequest
from urllib.request import urlopen

from google.auth.transport.requests import Request
from google.oauth2.service_account import Credentials
from sqlalchemy.orm import Session

from app.core.config import Settings
from app.core.database import execute_query, query_one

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


# Xử lý tối đa một delivery, giữ retry bền vững và không lộ token trong log.
def process_push_outbox(db: Session, settings: Settings) -> None:
    configured_json = settings.fcm_service_account_json
    service_account_json = configured_json.get_secret_value().strip() if configured_json else ""
    if not service_account_json:
        db.rollback()
        return

    row = query_one(
        db,
        """SELECT o.id,o.device_id,o.user_id,o.source_table,o.source_notification_id,
                  o.role,o.reference_type,o.reference_id,o.attempt_count,d.token
           FROM metalift.push_delivery_outbox o
           JOIN metalift.push_devices d ON d.id=o.device_id AND d.user_id=o.user_id
           WHERE o.status='PENDING' AND o.next_attempt_at<=clock_timestamp() AND d.is_active
           ORDER BY o.next_attempt_at,o.id LIMIT 1 FOR UPDATE OF o SKIP LOCKED""",
        {},
    )
    if row is None:
        db.rollback()
        return

    try:
        _send_fcm_message(service_account_json, str(row["token"]), row)
    except InvalidFcmToken:
        execute_query(
            db,
            "UPDATE metalift.push_devices SET is_active=false WHERE id=:device_id",
            {"device_id": row["device_id"]},
        )
        execute_query(
            db,
            """UPDATE metalift.push_delivery_outbox SET status='FAILED',
               attempt_count=attempt_count+1,last_error='INVALID_TOKEN'
               WHERE id=:id""",
            {"id": row["id"]},
        )
        db.commit()
        return
    except Exception as error:
        attempts = int(row["attempt_count"]) + 1
        execute_query(
            db,
            """UPDATE metalift.push_delivery_outbox SET
               attempt_count=:attempts,
               next_attempt_at=clock_timestamp()+make_interval(secs=>LEAST(900,15*(2^:attempts))),
               status=CASE WHEN :attempts>=8 THEN 'FAILED' ELSE 'PENDING' END,
               last_error=:last_error WHERE id=:id""",
            {
                "id": row["id"],
                "attempts": attempts,
                "last_error": type(error).__name__[:64],
            },
        )
        db.commit()
        return

    execute_query(
        db,
        """UPDATE metalift.push_delivery_outbox SET status='SENT',
           attempt_count=attempt_count+1,sent_at=clock_timestamp(),last_error=NULL
           WHERE id=:id""",
        {"id": row["id"]},
    )
    db.commit()
