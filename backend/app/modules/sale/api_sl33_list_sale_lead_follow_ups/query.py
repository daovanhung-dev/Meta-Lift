"""Các câu SQL phục vụ API Sale."""

SQL_01 = (
    "FROM metalift.lead_follow_ups f\n"
    "      WHERE f.lead_id = :lead_id AND f.sale_id = :sale_id\n"
    "        AND (CAST(:status AS TEXT) IS NULL OR f.status = :status)"
)


SQL_02 = (
    'SELECT f.id AS "followUpId", f.lead_id AS "leadId", f.sale_id AS '
    '"saleId",\n'
    '          f.scheduled_at AS "scheduledAt", f.purpose, f.status,\n'
    '          f.completed_at AS "completedAt", f.notified_at AS '
    '"notifiedAt",\n'
    '          f.related_communication_id AS "relatedCommunicationId",\n'
    "          (f.status = 'SCHEDULED' AND f.scheduled_at < "
    'clock_timestamp()) AS "isOverdue",\n'
    '          f.created_at AS "createdAt", f.updated_at AS "updatedAt" '
)


SQL_03 = (
    " ORDER BY CASE WHEN f.status = 'SCHEDULED' THEN 0 ELSE 1 END,\n"
    "              f.scheduled_at ASC, f.id DESC LIMIT :limit OFFSET "
    ":offset"
)


SQL_04 = "SELECT count(*) AS total "
