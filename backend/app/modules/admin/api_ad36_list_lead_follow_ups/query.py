"""Truy vấn lịch follow-up và tính trạng thái quá hạn."""

SQL_LEAD = "SELECT sale_id FROM metalift.leads WHERE id = :lead_id"
SQL_FROM = """
FROM metalift.lead_follow_ups f
WHERE f.lead_id = :lead_id
  AND (:manager_scope = FALSE OR f.sale_id = ANY(CAST(:managed_sale_ids AS UUID[])))
  AND (CAST(:status AS TEXT) IS NULL OR f.status = :status)
  AND (CAST(:from_at AS TIMESTAMPTZ) IS NULL OR f.scheduled_at >= :from_at)
  AND (CAST(:to_at AS TIMESTAMPTZ) IS NULL OR f.scheduled_at < :to_at)
"""
SQL_ROWS = (
    """
SELECT f.id AS "followUpId", f.lead_id AS "leadId", f.sale_id AS "saleId",
       f.scheduled_at AS "scheduledAt", f.purpose, f.status,
       f.completed_at AS "completedAt", f.related_communication_id AS "relatedCommunicationId",
       (f.status = 'SCHEDULED' AND f.scheduled_at < clock_timestamp()) AS "isOverdue",
       NULL::jsonb AS "reminderSummary"
"""
    + SQL_FROM
    + """
ORDER BY f.scheduled_at DESC, f.id DESC LIMIT :limit OFFSET :offset
"""
)
SQL_COUNT = "SELECT count(*) AS total " + SQL_FROM
