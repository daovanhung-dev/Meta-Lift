"""Truy vấn lịch, SiteVisit và reminder của Project."""

SQL_FROM = """
FROM metalift.visit_schedules vs
JOIN metalift.sites s ON s.id = vs.site_id AND s.project_id = vs.project_id
WHERE vs.project_id = :project_id
  AND (CAST(:site_id AS UUID) IS NULL OR vs.site_id = :site_id)
  AND (CAST(:purpose AS TEXT) IS NULL OR vs.purpose = :purpose)
  AND (CAST(:status AS TEXT) IS NULL OR vs.status = :status)
  AND (CAST(:from_at AS TIMESTAMPTZ) IS NULL OR vs.scheduled_at >= :from_at)
  AND (CAST(:to_at AS TIMESTAMPTZ) IS NULL OR vs.scheduled_at <= :to_at)
"""

SQL_ROWS = (
    """
SELECT vs.id AS "scheduleId", vs.project_id AS "projectId", vs.site_id AS "siteId",
       vs.technician_id AS "technicianId", vs.scheduled_at AS "scheduledAt",
       vs.purpose, vs.status, vs.replaces_schedule_id AS "replacesScheduleId",
       vs.created_at AS "createdAt",
       (SELECT v.id FROM metalift.site_visits v WHERE v.schedule_id = vs.id LIMIT 1)
         AS "siteVisitId",
       (SELECT jsonb_build_object(
           'status', rs.status,
           'dueLocalDates', coalesce((SELECT jsonb_agg(ro.scheduled_date ORDER BY ro.scheduled_date)
                FROM metalift.reminder_outbox ro WHERE ro.series_id = rs.id), '[]'::jsonb),
           'sentLocalDates', coalesce((SELECT jsonb_agg(
                ro.scheduled_date ORDER BY ro.scheduled_date)
                FROM metalift.reminder_outbox ro
                WHERE ro.series_id = rs.id AND ro.status = 'SENT'), '[]'::jsonb))
        FROM metalift.reminder_series rs
        WHERE rs.schedule_id = vs.id
        ORDER BY rs.created_at DESC, rs.id DESC LIMIT 1) AS "reminderSeries"
"""
    + SQL_FROM
    + """
ORDER BY vs.scheduled_at DESC, vs.id DESC LIMIT :limit OFFSET :offset
"""
)

SQL_COUNT = "SELECT count(*) AS total " + SQL_FROM
