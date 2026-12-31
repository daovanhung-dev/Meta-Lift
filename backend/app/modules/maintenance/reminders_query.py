"""Các câu SQL dùng chung theo nghiệp vụ."""

SQL_ENQUEUE_SERVICE_REMINDERS_1 = (
    "INSERT INTO metalift.service_reminder_outbox\n"
    "                   (schedule_id, recipient_user_id, scheduled_date)\n"
    "                   VALUES (:schedule_id, :recipient_user_id, "
    ":scheduled_date)\n"
    "                   ON CONFLICT (schedule_id, recipient_user_id, "
    "scheduled_date) DO NOTHING"
)


SQL_SUPERSEDE_SERVICE_REMINDERS_1 = (
    "UPDATE metalift.service_reminder_outbox\n"
    "               SET status = 'SUPERSEDED'\n"
    "               WHERE schedule_id = :schedule_id AND status IN "
    "('PENDING', 'FAILED')"
)
