"""Các câu SQL phục vụ API này."""

SQL_001 = """
            SELECT id FROM metalift.admin_notifications
            WHERE id = :id AND recipient_admin_id = :admin_id FOR UPDATE
            """

SQL_002 = """
            UPDATE metalift.admin_notifications SET read_at = coalesce(read_at, clock_timestamp())
            WHERE id = :id RETURNING id AS "notificationId", kind, message,
                created_at AS "createdAt", sent_at AS "sentAt", read_at AS "readAt",
                related_entity_type AS "relatedEntityType",
                related_entity_id AS "relatedEntityId"
            """
