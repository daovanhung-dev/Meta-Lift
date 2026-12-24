"""Truy vấn Site, lượt khảo sát, số đo và báo cáo OH."""

SQL_SITE = """
SELECT p.id AS "projectId", s.id AS "siteId", p.stage AS "projectStage",
       s.address AS "siteAddress", s.created_at AS "siteCreatedAt"
FROM metalift.projects p
JOIN metalift.sites s ON s.project_id = p.id
WHERE p.id = :project_id AND s.id = :site_id
"""
SQL_VISITS = """
SELECT v.id AS "siteVisitId", vs.purpose AS "milestoneType", v.visited_at AS "lastSurveyAt",
       v.technician_id AS "technicianId", v.review_status AS "reviewStatus",
       v.visit_recognized AS "visitRecognized",
       CASE WHEN v.visit_recognized AND sc.id IS NOT NULL THEN 'COMPLETED'
            WHEN v.review_status = 'REJECTED' THEN 'REJECTED'
            ELSE 'IN_PROGRESS' END AS status,
       sc.measurements AS "measurementsSummary", sc.condition_notes AS "conditionNotes",
       v.site_id AS "siteId"
FROM metalift.site_visits v
JOIN metalift.visit_schedules vs ON vs.id = v.schedule_id
LEFT JOIN metalift.site_conditions sc ON sc.site_visit_id = v.id
WHERE v.project_id = :project_id AND v.site_id = :site_id
ORDER BY v.visited_at DESC, v.id DESC
LIMIT 100
"""
SQL_REPORT = """
SELECT id AS "reportId", site_visit_id AS "siteVisitId", oh_completed_at AS "ohCompletedAt",
       report_content AS conclusion, submitted_by AS "preparedBy", completed_at AS "completedAt"
FROM metalift.construction_reports WHERE project_id = :project_id AND site_id = :site_id
"""
SQL_NEXT_SCHEDULE = """
SELECT id AS "scheduleId", scheduled_at AS "scheduledAt", purpose, technician_id AS "technicianId"
FROM metalift.visit_schedules
WHERE project_id = :project_id AND site_id = :site_id AND status = 'SCHEDULED'
  AND scheduled_at >= clock_timestamp()
ORDER BY scheduled_at, id LIMIT 1
"""
