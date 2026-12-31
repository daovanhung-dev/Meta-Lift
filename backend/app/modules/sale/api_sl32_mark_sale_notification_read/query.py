"""Các câu SQL của API Sale."""

SQL_01 = """UPDATE metalift.sale_notifications SET read_at = coalesce(read_at, clock_timestamp())
          WHERE id = :notification_id AND recipient_sale_id = :sale_id
          RETURNING id AS "notificationId", kind, message,
            created_at AS "createdAt", sent_at AS "sentAt", read_at AS "readAt",
            reference_type AS "referenceType", reference_id AS "referenceId\""""
