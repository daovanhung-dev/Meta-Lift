"""Truy vấn chi tiết một lịch khảo sát và tài nguyên liên quan."""

SQL_DETAIL = """
SELECT vs.id AS "scheduleId", vs.project_id AS "projectId", vs.site_id AS "siteId",
       vs.technician_id AS "technicianId", vs.scheduled_at AS "scheduledAt",
       vs.purpose, vs.status, vs.replaces_schedule_id AS "replacesScheduleId",
       vs.created_at AS "createdAt",
       s.address AS "siteAddress",
       coalesce(p.owner_service_name, cu.service_name, p.owner_full_name,
                cu.full_name, p.id::text) AS "projectName",
       jsonb_build_object('displayName', coalesce(p.owner_full_name, cu.full_name, ''),
                          'phone', coalesce(p.owner_phone, cu.phone, '')) AS owner,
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
FROM metalift.visit_schedules vs
JOIN metalift.projects p ON p.id = vs.project_id
JOIN metalift.sites s ON s.id = vs.site_id AND s.project_id = vs.project_id
LEFT JOIN metalift.customers cu ON cu.id = p.customer_id
WHERE vs.id = :schedule_id
"""

SQL_CHANGE_REQUESTS = """
SELECT id AS "requestId", schedule_id AS "scheduleId", requested_action AS "requestedAction",
       status, requested_at AS "requestedAt", requested_datetime AS "requestedDateTime",
       reason, decision_reason AS "decisionReason"
FROM metalift.schedule_change_requests
WHERE schedule_id = :schedule_id
ORDER BY requested_at DESC, id DESC
"""

SQL_SITE_VISIT = """
SELECT v.id AS "siteVisitId", v.schedule_id AS "scheduleId", v.visited_at AS "visitedAt",
       v.status,
       CASE WHEN vs.purpose = 'INITIAL_SURVEY' THEN 'NOT_REQUIRED'
            WHEN NOT EXISTS (SELECT 1 FROM metalift.location_checks lc
                             WHERE lc.site_visit_id = v.id) THEN 'NOT_SUBMITTED'
            ELSE v.review_status END AS "locationReviewStatus"
FROM metalift.site_visits v
JOIN metalift.visit_schedules vs ON vs.id = v.schedule_id
WHERE v.schedule_id = :schedule_id
"""
