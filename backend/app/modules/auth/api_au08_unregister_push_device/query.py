"""Câu SQL quản lý thiết bị nhận thông báo."""

VIEW_UNREGISTER_PUSH_DEVICE_1 = (
    "DELETE FROM metalift.push_devices\n           WHERE user_id=:user_id AND token=:token"
)
