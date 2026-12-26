"""Kiểm thử payload Android push không làm lộ nội dung nghiệp vụ."""

from app.modules.notifications.push_delivery import build_fcm_payload


# Tạo payload FCM tối thiểu đại diện một notification đã lưu.
def _notification_row() -> dict[str, str]:
    return {
        "role": "TECHNICIAN",
        "source_table": "engineer_notifications",
        "source_notification_id": "a25f1d72-a3cb-4e30-a304-691590910860",
        "reference_type": "PROJECT",
        "reference_id": "d70c80fa-a4ac-4fa4-a23d-778ed5593661",
    }


# Xác nhận notification chỉ hiển thị nội dung chung và giữ metadata mở inbox.
def test_fcm_payload_has_generic_body_and_role_metadata() -> None:
    payload = build_fcm_payload(_notification_row(), "fcm-test-token")
    message = payload["message"]
    data = message["data"]

    assert message["token"] == "fcm-test-token"
    assert message["notification"] == {
        "title": "Meta Lift",
        "body": "Bạn có thông báo mới. Mở Meta Lift để xem chi tiết.",
    }
    assert data == {
        "role": "TECHNICIAN",
        "notificationId": "a25f1d72-a3cb-4e30-a304-691590910860",
        "sourceTable": "engineer_notifications",
        "referenceType": "PROJECT",
        "referenceId": "d70c80fa-a4ac-4fa4-a23d-778ed5593661",
    }
    assert message["android"]["priority"] == "HIGH"


# Không tạo reference giả khi thông báo không trỏ tới hồ sơ nghiệp vụ.
def test_fcm_payload_omits_missing_reference_metadata() -> None:
    row = _notification_row()
    del row["reference_type"]
    del row["reference_id"]

    data = build_fcm_payload(row, "fcm-test-token")["message"]["data"]

    assert "referenceType" not in data
    assert "referenceId" not in data
