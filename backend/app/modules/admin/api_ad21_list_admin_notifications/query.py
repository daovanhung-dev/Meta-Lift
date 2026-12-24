"""Các câu SQL phục vụ API này."""

SQL_001 = """
            SELECT id AS "notificationId", kind, message, created_at AS "createdAt",
                sent_at AS "sentAt", read_at AS "readAt",
                related_entity_type AS "relatedEntityType",
                related_entity_id AS "relatedEntityId",
                kind AS "eventType",
                CASE WHEN sent_at IS NULL THEN 'PENDING' ELSE 'SENT' END AS "deliveryStatus",
                NULL::text AS severity, NULL::boolean AS "actionRequired"
            FROM metalift.admin_notifications WHERE {_arg0}
            ORDER BY created_at DESC, id LIMIT :limit OFFSET :offset
        """

SQL_002 = """SELECT count(*) AS total FROM metalift.admin_notifications WHERE {_arg0}"""
