"""Các câu SQL kiểm tra và đánh dấu notification Customer đã đọc."""

SQL_LOCK_NOTIFICATION = """
SELECT id AS "notificationId", kind, message, created_at AS "createdAt",
       sent_at AS "sentAt", read_at AS "readAt",
       reference_type AS "referenceType", reference_id AS "referenceId"
FROM metalift.guest_notifications
WHERE id = :notification_id AND recipient_user_id = :customer_id
FOR UPDATE
"""

SQL_MARK_READ = """
UPDATE metalift.guest_notifications
SET read_at = COALESCE(read_at, clock_timestamp())
WHERE id = :notification_id AND recipient_user_id = :customer_id
RETURNING id AS "notificationId", kind, message, created_at AS "createdAt",
          sent_at AS "sentAt", read_at AS "readAt",
          reference_type AS "referenceType", reference_id AS "referenceId"
"""
