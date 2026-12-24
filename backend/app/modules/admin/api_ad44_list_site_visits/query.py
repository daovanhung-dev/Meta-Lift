"""Các câu truy vấn lượt khảo sát và feedback."""

SQL_FROM = """
FROM metalift.site_visits v
JOIN metalift.user_accounts tech ON tech.id = v.technician_id
WHERE v.project_id = :project_id
  AND (CAST(:site_id AS UUID) IS NULL OR v.site_id = :site_id)
  AND (CAST(:technician_id AS UUID) IS NULL OR v.technician_id = :technician_id)
  AND (CAST(:gps_status AS TEXT) IS NULL OR v.gps_status = :gps_status)
  AND (CAST(:review_status AS TEXT) IS NULL OR v.review_status = :review_status)
  AND (CAST(:from_at AS TIMESTAMPTZ) IS NULL OR v.visited_at >= :from_at)
  AND (CAST(:to_at AS TIMESTAMPTZ) IS NULL OR v.visited_at < :to_at)
"""

SQL_ROWS = (
    """
SELECT v.id AS "siteVisitId", v.project_id AS "projectId", v.site_id AS "siteId",
       v.schedule_id AS "scheduleId", v.technician_id AS "technicianId",
       tech.display_name AS "technicianName", v.visited_at AS "visitedAt",
       v.gps_status AS "gpsStatus", v.distance_meters AS "distanceMeters",
       v.review_status AS "reviewStatus", v.visit_recognized AS "visitRecognized",
       (SELECT f.rating FROM metalift.visit_feedback f WHERE f.site_visit_id = v.id
        ORDER BY f.submitted_at DESC, f.id DESC LIMIT 1) AS "feedbackRating",
       (SELECT vs.id FROM metalift.visit_schedules vs
        WHERE vs.project_id = v.project_id AND vs.site_id = v.site_id
          AND vs.status = 'SCHEDULED' AND vs.scheduled_at > v.visited_at
        ORDER BY vs.scheduled_at, vs.id LIMIT 1) AS "nextScheduleId"
"""
    + SQL_FROM
    + """
ORDER BY v.visited_at DESC, v.id DESC LIMIT :limit OFFSET :offset
"""
)

SQL_COUNT = "SELECT count(*) AS total " + SQL_FROM
SQL_PROJECT_EXISTS = "SELECT id FROM metalift.projects WHERE id = :project_id"
SQL_SITE_BELONGS = "SELECT id FROM metalift.sites WHERE id = :site_id AND project_id = :project_id"
