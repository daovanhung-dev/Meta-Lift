"""Truy vấn SiteVisit cùng GPS mới nhất, hiện trạng và báo cáo OH."""

SQL_VISIT = """
SELECT v.id AS "siteVisitId", v.schedule_id AS "scheduleId",
       v.visited_at AS "visitedAt", v.status,
       CASE WHEN vs.purpose = 'INITIAL_SURVEY' THEN 'NOT_REQUIRED'
            WHEN NOT EXISTS (SELECT 1 FROM metalift.location_checks lc
                             WHERE lc.site_visit_id = v.id) THEN 'NOT_SUBMITTED'
            ELSE v.review_status END AS "locationReviewStatus",
       v.project_id AS "projectId", v.site_id AS "siteId", vs.purpose,
       v.technician_id AS "technicianId"
FROM metalift.site_visits v
JOIN metalift.visit_schedules vs ON vs.id = v.schedule_id
WHERE v.id = :site_visit_id
"""

SQL_LATEST_LOCATION_CHECK = """
SELECT lc.id AS "locationCheckId", lc.captured_at AS "capturedAt",
       lc.latitude, lc.longitude, lc.accuracy_meters AS "accuracyMeters",
       lc.target_latitude AS "targetLatitude", lc.target_longitude AS "targetLongitude",
       round(lc.distance_meters)::integer AS "distanceMeters",
       lc.technician_confirmed_unavailable AS "technicianConfirmedUnavailable",
       coalesce(lc.review_status, v.review_status) AS "reviewStatus",
       coalesce(lc.reviewed_at, v.decided_at) AS "reviewedAt",
       coalesce(lc.review_reason, v.reason) AS "reviewReason"
FROM metalift.location_checks lc
JOIN metalift.site_visits v ON v.id = lc.site_visit_id
WHERE lc.site_visit_id = :site_visit_id
ORDER BY lc.checked_at DESC, lc.id DESC LIMIT 1
"""

SQL_CONDITION = """
SELECT id AS "conditionId", site_visit_id AS "siteVisitId", measurements,
       condition_notes AS "conditionNotes", recorded_at AS "recordedAt",
       updated_at AS "updatedAt"
FROM metalift.site_conditions WHERE site_visit_id = :site_visit_id
"""

SQL_REPORT = """
SELECT id AS "reportId", project_id AS "projectId", site_id AS "siteId",
       site_visit_id AS "siteVisitId", oh_completed_at AS "ohCompletedAt",
       report_content AS "reportContent", completed_at AS "completedAt",
       submitted_by AS "technicianId"
FROM metalift.construction_reports WHERE site_visit_id = :site_visit_id
"""
