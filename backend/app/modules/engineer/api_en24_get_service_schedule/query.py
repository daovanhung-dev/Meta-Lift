"""Truy vấn chi tiết lịch dịch vụ thuộc assignment hiện hành."""

SQL_DETAIL = """
SELECT ss.id AS "serviceScheduleId", ss.project_id AS "projectId",
       ss.site_id AS "siteId", ss.technician_id AS "technicianId",
       ss.scheduled_at AS "serviceDate", ss.service_kind AS "serviceKind",
       ss.status, ss.completed_at AS "completedAt",
       s.address AS "siteAddress",
       jsonb_build_object('displayName', cu.full_name, 'phone', cu.phone) AS owner,
       (SELECT CASE WHEN count(*) = 0 THEN NULL ELSE jsonb_build_object(
           'status', CASE WHEN count(*) FILTER (WHERE r.status = 'SUPERSEDED') > 0
                          THEN 'SUPERSEDED' ELSE 'ACTIVE' END,
           'dueLocalDates', coalesce(
               jsonb_agg(r.scheduled_date ORDER BY r.scheduled_date), '[]'::jsonb),
           'sentLocalDates', coalesce(jsonb_agg(r.scheduled_date ORDER BY r.scheduled_date)
                FILTER (WHERE r.status = 'SENT'), '[]'::jsonb)) END
        FROM metalift.service_reminder_outbox r WHERE r.schedule_id = ss.id)
         AS "reminderSeries"
FROM metalift.service_schedules ss
JOIN metalift.projects p ON p.id = ss.project_id
JOIN metalift.sites s ON s.id = ss.site_id AND s.project_id = ss.project_id
JOIN metalift.customers cu ON cu.id = ss.customer_id
JOIN metalift.technical_assignments ta
  ON ta.project_id = ss.project_id AND ta.technician_id = :technician_id
 AND ta.status = 'ACTIVE'
WHERE ss.id = :service_schedule_id AND ss.technician_id = :technician_id
"""
