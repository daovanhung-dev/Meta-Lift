"""Truy vấn lịch sử service record và trạng thái lịch."""

SQL_FROM = """
FROM metalift.service_schedules ss
JOIN metalift.sites s ON s.id = ss.site_id AND s.project_id = ss.project_id
LEFT JOIN metalift.service_records sr ON sr.schedule_id = ss.id
LEFT JOIN metalift.user_accounts tech ON tech.id = ss.technician_id
WHERE ss.project_id = :project_id
  AND (CAST(:site_id AS UUID) IS NULL OR ss.site_id = :site_id)
  AND (CAST(:technician_id AS UUID) IS NULL OR ss.technician_id = :technician_id)
  AND (CAST(:service_kind AS TEXT) IS NULL OR ss.service_kind = :service_kind)
  AND (CAST(:status AS TEXT) IS NULL OR ss.status = :status)
  AND (CAST(:from_at AS TIMESTAMPTZ) IS NULL
       OR COALESCE(sr.performed_at, ss.updated_at) >= :from_at)
  AND (CAST(:to_at AS TIMESTAMPTZ) IS NULL OR COALESCE(sr.performed_at, ss.updated_at) < :to_at)
  AND ss.status <> 'SCHEDULED'
"""
SQL_ROWS = (
    """
SELECT sr.id AS "serviceRecordId", ss.id AS "scheduleId", ss.site_id AS "siteId",
       ss.technician_id AS "technicianId", tech.display_name AS "technicianName",
       ss.service_kind AS "serviceType",
       ss.scheduled_at AS "scheduledAt", sr.performed_at AS "performedAt", ss.status,
       sr.completion_status AS "completionStatus", sr.notes AS "resultSummary",
       sr.checklist AS checklist, sr.evidence_refs AS "evidenceRefs",
       sr.homeowner_name AS "homeownerName",
       sr.homeowner_signature_ref AS "homeownerSignatureRef",
       sr.technician_signature_ref AS "technicianSignatureRef",
       sr.photos AS photos,
       ss.next_schedule_id AS "nextScheduleId",
       (SELECT jsonb_build_object(
            'feedbackId', sf.id, 'rating', sf.rating, 'comment', sf.comment,
            'customerDisplayName', sf.customer_display_name, 'submittedAt', sf.submitted_at)
        FROM metalift.service_feedback sf
        WHERE sf.service_schedule_id = ss.id
        ORDER BY sf.submitted_at DESC, sf.id DESC LIMIT 1) AS feedback
"""
    + SQL_FROM
    + """
ORDER BY COALESCE(sr.performed_at, ss.updated_at) DESC, ss.id DESC
LIMIT :limit OFFSET :offset
"""
)
SQL_COUNT = "SELECT count(*) AS total " + SQL_FROM
SQL_PROJECT_EXISTS = "SELECT id FROM metalift.projects WHERE id = :project_id"
SQL_SITE_BELONGS = "SELECT id FROM metalift.sites WHERE id = :site_id AND project_id = :project_id"
