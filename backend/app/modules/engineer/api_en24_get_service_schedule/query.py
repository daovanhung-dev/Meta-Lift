"""Truy vấn chi tiết lịch dịch vụ thuộc assignment hiện hành."""

SQL_DETAIL = """
SELECT ss.id AS "serviceScheduleId", ss.project_id AS "projectId",
       ss.site_id AS "siteId", ss.technician_id AS "technicianId",
       ss.scheduled_at AS "serviceDate", ss.service_kind AS "serviceKind", ss.status,
       s.latitude, s.longitude,
       (SELECT status FROM metalift.service_checkins WHERE schedule_id=ss.id) AS "checkinStatus",
       s.address AS "siteAddress", w.current_step AS "workflowStep",
       CASE WHEN bm11.id IS NULL THEN NULL ELSE jsonb_build_object(
           'templateId', bm11.id, 'elevatorType', bm11.elevator_type,
           'version', bm11.version, 'items', bm11.items) END AS "maintenanceTemplate",
       jsonb_build_object('displayName', cu.full_name, 'phone', cu.phone) AS owner,
       (SELECT CASE WHEN count(*) = 0 THEN NULL ELSE jsonb_build_object(
           'status', CASE WHEN count(*) FILTER (WHERE r.status = 'SUPERSEDED') > 0
                          THEN 'SUPERSEDED' ELSE 'ACTIVE' END,
           'dueLocalDates', coalesce(
               jsonb_agg(r.scheduled_date ORDER BY r.scheduled_date), '[]'::jsonb),
           'sentLocalDates', coalesce(jsonb_agg(r.scheduled_date ORDER BY r.scheduled_date)
                FILTER (WHERE r.status = 'SENT'), '[]'::jsonb)) END
        FROM metalift.service_reminder_outbox r WHERE r.schedule_id = ss.id)
         AS "reminderSeries",
       (SELECT jsonb_build_object(
            'feedbackId', sf.id, 'rating', sf.rating, 'comment', sf.comment,
            'customerDisplayName', sf.customer_display_name, 'submittedAt', sf.submitted_at)
        FROM metalift.service_feedback sf
        WHERE sf.service_schedule_id = ss.id
        ORDER BY sf.submitted_at DESC, sf.id DESC LIMIT 1) AS "customerFeedback"
FROM metalift.service_schedules ss
JOIN metalift.projects p ON p.id = ss.project_id
JOIN metalift.sites s ON s.id = ss.site_id AND s.project_id = ss.project_id
JOIN metalift.site_workflows w ON w.site_id = ss.site_id
LEFT JOIN LATERAL (
    SELECT t.id, t.elevator_type, t.version, t.items
    FROM metalift.service_maintenance_templates t
    WHERE t.elevator_type = w.elevator_type AND t.status = 'ACTIVE'
    ORDER BY t.version DESC LIMIT 1
) bm11 ON TRUE
JOIN metalift.customers cu ON cu.id = ss.customer_id
WHERE ss.id = :service_schedule_id AND ss.technician_id = :technician_id
"""
