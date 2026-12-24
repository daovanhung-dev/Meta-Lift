"""Các câu truy vấn lượt đến và dữ liệu vị trí liên quan."""

SQL_DETAIL = """
SELECT v.id AS "siteVisitId", v.project_id AS "projectId", v.site_id AS "siteId",
       v.schedule_id AS "scheduleId", v.technician_id AS "technicianId",
       tech.display_name AS "technicianName", v.visited_at AS "visitedAt",
       v.gps_status AS "gpsStatus", v.distance_meters AS "distanceMeters",
       v.review_status AS "reviewStatus", v.technician_confirmed_at AS "technicianConfirmedAt",
       v.visit_recognized AS "visitRecognized", v.reason,
       jsonb_build_object('address', s.address, 'latitude', s.latitude,
                          'longitude', s.longitude) AS site,
       jsonb_build_object('scheduledAt', vs.scheduled_at, 'purpose', vs.purpose,
                          'status', vs.status) AS schedule,
       (SELECT coalesce(jsonb_agg(checks.row_data ORDER BY checks."checkedAt", checks.id),
                        '[]'::jsonb)
        FROM (SELECT lc.id, lc.checked_at AS "checkedAt",
                     jsonb_build_object('checkedAt', lc.checked_at,
                       'distanceMeters', lc.distance_meters,
                       'latitude', lc.latitude, 'longitude', lc.longitude) AS row_data
              FROM metalift.location_checks lc WHERE lc.site_visit_id = v.id
              ORDER BY lc.checked_at DESC, lc.id DESC LIMIT 50) checks) AS "locationChecks",
       (SELECT count(*) FROM metalift.location_checks lc WHERE lc.site_visit_id = v.id)
         AS "locationChecksCount",
       (SELECT coalesce(jsonb_agg(jsonb_build_object('rating', f.rating, 'comment', f.comment,
                           'submittedAt', f.submitted_at) ORDER BY f.submitted_at DESC),
                        '[]'::jsonb)
        FROM metalift.visit_feedback f WHERE f.site_visit_id = v.id) AS "customerFeedback"
FROM metalift.site_visits v
JOIN metalift.sites s ON s.id = v.site_id AND s.project_id = v.project_id
JOIN metalift.visit_schedules vs ON vs.id = v.schedule_id
JOIN metalift.user_accounts tech ON tech.id = v.technician_id
WHERE v.id = :site_visit_id
"""

SQL_AUDIT_READ = """
INSERT INTO metalift.audit_events
    (actor_id, actor_role, action, entity_type, entity_id, reason)
VALUES (:actor_id, 'ADMIN', 'SITE_VISIT_DETAIL_READ', 'SITE_VISIT', :entity_id,
        'Admin accessed site visit and location evidence')
"""
