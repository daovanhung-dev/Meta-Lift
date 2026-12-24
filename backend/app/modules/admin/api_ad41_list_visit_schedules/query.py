"""Các câu truy vấn lịch khảo sát và trạng thái quá hạn."""

SQL_FROM = """
FROM metalift.visit_schedules vs
JOIN metalift.user_accounts tech ON tech.id = vs.technician_id
WHERE (CAST(:project_id AS UUID) IS NULL OR vs.project_id = :project_id)
  AND (CAST(:site_id AS UUID) IS NULL OR vs.site_id = :site_id)
  AND (CAST(:technician_id AS UUID) IS NULL OR vs.technician_id = :technician_id)
  AND (CAST(:status AS TEXT) IS NULL OR vs.status = :status)
  AND (CAST(:purpose AS TEXT) IS NULL OR vs.purpose = :purpose)
  AND (CAST(:from_at AS TIMESTAMPTZ) IS NULL OR vs.scheduled_at >= :from_at)
  AND (CAST(:to_at AS TIMESTAMPTZ) IS NULL OR vs.scheduled_at < :to_at)
  AND (CAST(:is_overdue AS BOOLEAN) IS NULL OR
       ((vs.status = 'SCHEDULED' AND vs.scheduled_at < clock_timestamp()
          AND NOT EXISTS (SELECT 1 FROM metalift.site_visits v WHERE v.schedule_id = vs.id))
        = :is_overdue))
"""

SQL_ROWS = (
    """
SELECT vs.id AS "scheduleId", vs.project_id AS "projectId", vs.site_id AS "siteId",
       vs.technician_id AS "technicianId", tech.display_name AS "technicianName",
       vs.scheduled_at AS "scheduledAt", vs.purpose, vs.status,
       vs.replaces_schedule_id AS "replacesScheduleId", vs.created_at AS "createdAt",
       (vs.status = 'SCHEDULED' AND vs.scheduled_at < clock_timestamp()
        AND NOT EXISTS (SELECT 1 FROM metalift.site_visits v WHERE v.schedule_id = vs.id))
         AS "isOverdue",
       (SELECT v.id FROM metalift.site_visits v WHERE v.schedule_id = vs.id LIMIT 1)
         AS "siteVisitId",
       (SELECT count(*) FROM metalift.reminder_series rs
        JOIN metalift.reminder_outbox ro ON ro.series_id = rs.id
        WHERE rs.schedule_id = vs.id AND rs.status = 'ACTIVE') AS "plannedReminderCount"
"""
    + SQL_FROM
    + """
ORDER BY vs.scheduled_at DESC, vs.id DESC LIMIT :limit OFFSET :offset
"""
)

SQL_COUNT = "SELECT count(*) AS total " + SQL_FROM

SQL_DETAIL = """
SELECT vs.id AS "scheduleId", vs.project_id AS "projectId", vs.site_id AS "siteId",
       vs.technician_id AS "technicianId", tech.display_name AS "technicianName",
       vs.scheduled_at AS "scheduledAt", vs.purpose, vs.status,
       vs.replaces_schedule_id AS "previousScheduleId", vs.created_at AS "createdAt",
       p.stage AS "projectStage", s.address AS "siteAddress",
       (vs.status = 'SCHEDULED' AND vs.scheduled_at < clock_timestamp()
        AND NOT EXISTS (SELECT 1 FROM metalift.site_visits v WHERE v.schedule_id = vs.id))
         AS "isOverdue",
       (SELECT replacement.id FROM metalift.visit_schedules replacement
        WHERE replacement.replaces_schedule_id = vs.id
        ORDER BY replacement.created_at DESC, replacement.id DESC LIMIT 1)
         AS "replacementScheduleId"
FROM metalift.visit_schedules vs
JOIN metalift.user_accounts tech ON tech.id = vs.technician_id
JOIN metalift.projects p ON p.id = vs.project_id
JOIN metalift.sites s ON s.id = vs.site_id
WHERE vs.id = :schedule_id
"""

SQL_RELATED = """
SELECT id AS "changeRequestId", requested_action AS action, status,
       requested_at AS "requestedAt", reason, requested_datetime AS "requestedDateTime"
FROM metalift.schedule_change_requests WHERE schedule_id = :schedule_id
ORDER BY requested_at DESC, id DESC LIMIT 50
"""

SQL_REMINDERS = """
SELECT ro.id AS "reminderId", ro.recipient_user_id AS "recipientId",
       ro.scheduled_date AS "scheduledDate", ro.status, ro.created_at AS "createdAt"
FROM metalift.reminder_series rs
JOIN metalift.reminder_outbox ro ON ro.series_id = rs.id
WHERE rs.schedule_id = :schedule_id
ORDER BY ro.scheduled_date DESC, ro.id DESC LIMIT 50
"""

SQL_VISIT = """
SELECT id AS "siteVisitId", visited_at AS "visitedAt", gps_status AS "gpsStatus",
       review_status AS "reviewStatus", visit_recognized AS "visitRecognized"
FROM metalift.site_visits WHERE schedule_id = :schedule_id
"""
