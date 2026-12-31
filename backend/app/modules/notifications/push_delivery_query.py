"""Các câu SQL dùng chung theo nghiệp vụ."""

SQL_PROCESS_PUSH_OUTBOX_1 = (
    "SELECT o.id,o.device_id,o.user_id,o.source_table,o.source_notification"
    "_id,\n"
    "                  o.role,o.reference_type,o.reference_id,o.attempt_cou"
    "nt,d.token\n"
    "           FROM metalift.push_delivery_outbox o\n"
    "           JOIN metalift.push_devices d ON d.id=o.device_id AND "
    "d.user_id=o.user_id\n"
    "           WHERE o.status='PENDING' AND "
    "o.next_attempt_at<=clock_timestamp() AND d.is_active\n"
    "           ORDER BY o.next_attempt_at,o.id LIMIT 1 FOR UPDATE OF o "
    "SKIP LOCKED"
)


SQL_PROCESS_PUSH_OUTBOX_2 = "UPDATE metalift.push_devices SET is_active=false WHERE id=:device_id"


SQL_PROCESS_PUSH_OUTBOX_3 = (
    "UPDATE metalift.push_delivery_outbox SET status='FAILED',\n"
    "               attempt_count=attempt_count+1,last_error='INVALID_TOKEN"
    "'\n"
    "               WHERE id=:id"
)


SQL_PROCESS_PUSH_OUTBOX_4 = (
    "UPDATE metalift.push_delivery_outbox SET\n"
    "               attempt_count=:attempts,\n"
    "               next_attempt_at=clock_timestamp()+make_interval(secs=>L"
    "EAST(900,15*(2^:attempts))),\n"
    "               status=CASE WHEN :attempts>=8 THEN 'FAILED' ELSE "
    "'PENDING' END,\n"
    "               last_error=:last_error WHERE id=:id"
)


SQL_PROCESS_PUSH_OUTBOX_5 = (
    "UPDATE metalift.push_delivery_outbox SET status='SENT',\n"
    "           attempt_count=attempt_count+1,sent_at=clock_timestamp(),las"
    "t_error=NULL\n"
    "           WHERE id=:id"
)
