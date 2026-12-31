"""Câu SQL quản lý thiết bị nhận thông báo."""

VIEW_REGISTER_PUSH_DEVICE_1 = (
    "INSERT INTO metalift.push_devices(user_id,token,platform,is_active,las"
    "t_seen_at)\n"
    "           VALUES (:user_id,:token,:platform,true,clock_timestamp())\n"
    "           ON CONFLICT(token) DO UPDATE SET user_id=excluded.user_id,\n"
    "           platform=excluded.platform,is_active=true,last_seen_at=cloc"
    "k_timestamp()"
)
