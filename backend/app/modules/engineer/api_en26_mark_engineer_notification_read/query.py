"""Khóa, đọc và cập nhật trạng thái một notification Engineer."""

SQL_LOCK = """
SELECT id, read_at FROM metalift.engineer_notifications
WHERE id = :notification_id AND recipient_technician_id = :technician_id
FOR UPDATE
"""

SQL_MARK_READ = """
UPDATE metalift.engineer_notifications
SET read_at = coalesce(read_at, clock_timestamp())
WHERE id = :notification_id AND recipient_technician_id = :technician_id
RETURNING id AS "notificationId", kind, message, created_at AS "createdAt",
          sent_at AS "sentAt", read_at AS "readAt",
          reference_type AS "referenceType", reference_id AS "referenceId"
"""

SQL_AUDIT = """
INSERT INTO metalift.audit_events
    (actor_id, actor_role, action, entity_type, entity_id)
VALUES (:actor_id, 'TECHNICIAN', 'NOTIFICATION_READ', 'ENGINEER_NOTIFICATION', :notification_id)
"""
