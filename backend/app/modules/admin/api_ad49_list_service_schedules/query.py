"""Truy vấn lịch dịch vụ và trạng thái reminder outbox."""

SQL_FROM = """
FROM metalift.service_schedules ss
JOIN metalift.projects p ON p.id = ss.project_id
JOIN metalift.sites s ON s.id = ss.site_id AND s.project_id = ss.project_id
JOIN metalift.customers cu ON cu.id = ss.customer_id
WHERE (CAST(:project_id AS UUID) IS NULL OR ss.project_id = :project_id)
  AND (CAST(:site_id AS UUID) IS NULL OR ss.site_id = :site_id)
  AND (CAST(:technician_id AS UUID) IS NULL OR ss.technician_id = :technician_id)
  AND (CAST(:customer_id AS UUID) IS NULL OR ss.customer_id = :customer_id)
  AND (CAST(:service_kind AS TEXT) IS NULL OR ss.service_kind = :service_kind)
  AND (CAST(:status AS TEXT) IS NULL OR ss.status = :status)
  AND (CAST(:from_date AS DATE) IS NULL OR ss.scheduled_at >= :from_date)
  AND (CAST(:to_date AS DATE) IS NULL OR ss.scheduled_at < :to_date)
  AND (CAST(:is_overdue AS BOOLEAN) IS NULL OR
       ((ss.status = 'SCHEDULED' AND ss.scheduled_at <
         (clock_timestamp() AT TIME ZONE :business_timezone)::date)
        = :is_overdue))
"""
SQL_ROWS = (
    """
SELECT ss.id AS "scheduleId", ss.project_id AS "projectId", ss.site_id AS "siteId",
       cu.full_name AS "customerName", ss.technician_id AS "technicianId",
       ss.service_kind AS "serviceType", ss.scheduled_at AS "scheduledAt", ss.status,
       (ss.status = 'SCHEDULED' AND ss.scheduled_at <
        (clock_timestamp() AT TIME ZONE :business_timezone)::date)
          AS "isOverdue",
       jsonb_build_object(
          'plannedCount', (SELECT count(*) FROM metalift.service_reminder_outbox r
              WHERE r.schedule_id = ss.id),
          'pendingCount', (SELECT count(*) FROM metalift.service_reminder_outbox r
              WHERE r.schedule_id = ss.id AND r.status = 'PENDING'),
          'sentCount', (SELECT count(*) FROM metalift.service_reminder_outbox r
              WHERE r.schedule_id = ss.id AND r.status = 'SENT'),
          'failedCount', (SELECT count(*) FROM metalift.service_reminder_outbox r
              WHERE r.schedule_id = ss.id AND r.status = 'FAILED'))
          AS "reminderSummary",
       ss.completed_at AS "completedAt", ss.next_schedule_id AS "nextScheduleId"
"""
    + SQL_FROM
    + """
ORDER BY ss.scheduled_at, ss.id LIMIT :limit OFFSET :offset
"""
)
SQL_COUNT = "SELECT count(*) AS total " + SQL_FROM
