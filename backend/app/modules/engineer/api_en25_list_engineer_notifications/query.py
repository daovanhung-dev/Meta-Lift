"""Truy vấn thông báo riêng của Technician đang đăng nhập."""

SQL_FROM = """
FROM metalift.engineer_notifications n
WHERE n.recipient_technician_id = :technician_id
  AND (CAST(:kind AS TEXT) IS NULL OR n.kind = :kind)
  AND (CAST(:is_read AS BOOLEAN) IS NULL OR (n.read_at IS NOT NULL) = :is_read)
  AND (CAST(:from_at AS TIMESTAMPTZ) IS NULL OR n.created_at >= :from_at)
  AND (CAST(:to_at AS TIMESTAMPTZ) IS NULL OR n.created_at <= :to_at)
"""

SQL_ROWS = (
    """
SELECT n.id AS "notificationId", n.kind, n.message, n.created_at AS "createdAt",
       n.sent_at AS "sentAt", n.read_at AS "readAt",
       n.reference_type AS "referenceType", n.reference_id AS "referenceId"
"""
    + SQL_FROM
    + """
ORDER BY n.created_at DESC, n.id DESC LIMIT :limit OFFSET :offset
"""
)

SQL_COUNT = "SELECT count(*) AS total " + SQL_FROM
