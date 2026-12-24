"""Truy vấn giao tiếp của lead theo phạm vi Sale."""

SQL_LEAD = "SELECT sale_id FROM metalift.leads WHERE id = :lead_id"

SQL_FROM = """
FROM metalift.lead_communications c
JOIN metalift.leads l ON l.id = c.lead_id
JOIN metalift.user_accounts sale ON sale.id = c.sale_id
WHERE c.lead_id = :lead_id
  AND (:manager_scope = FALSE OR c.sale_id = ANY(CAST(:managed_sale_ids AS UUID[])))
  AND (CAST(:sale_id AS UUID) IS NULL OR c.sale_id = :sale_id)
  AND (CAST(:channel AS TEXT) IS NULL OR c.channel = :channel)
  AND (CAST(:from_at AS TIMESTAMPTZ) IS NULL OR c.occurred_at >= :from_at)
  AND (CAST(:to_at AS TIMESTAMPTZ) IS NULL OR c.occurred_at < :to_at)
"""

SQL_ROWS = (
    """
SELECT c.id AS "communicationId", c.lead_id AS "leadId", c.sale_id AS "saleId",
       sale.display_name AS "saleDisplayName", c.kind, c.channel, c.direction,
       c.occurred_at AS "occurredAt", c.duration_seconds AS "durationSeconds",
       c.recording_status = 'AVAILABLE' AS "recordingAvailable",
       c.analysis_status AS "analysisStatus",
       (SELECT ce.id FROM metalift.care_evaluations ce
        WHERE ce.communication_id = c.id ORDER BY ce.evaluated_at DESC, ce.id DESC LIMIT 1)
          AS "careEvaluationId"
"""
    + SQL_FROM
    + """
ORDER BY c.occurred_at DESC, c.id DESC LIMIT :limit OFFSET :offset
"""
)

SQL_COUNT = "SELECT count(*) AS total " + SQL_FROM
