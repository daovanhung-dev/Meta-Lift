"""Truy vấn các chỉ số tổng quan của Kỹ thuật."""

SQL_PROJECT_COUNTS = """
SELECT p.stage, count(DISTINCT p.id) AS total
FROM metalift.projects p
JOIN metalift.technical_assignments ta ON ta.project_id = p.id
WHERE ta.technician_id = :technician_id AND ta.status = 'ACTIVE'
GROUP BY p.stage
"""

SQL_UPCOMING_VISITS = """
SELECT vs.id AS "scheduleId", vs.site_id AS "siteId", s.address AS "siteAddress",
       vs.scheduled_at AS "scheduledAt", vs.purpose, vs.status
FROM metalift.visit_schedules vs
JOIN metalift.sites s ON s.id = vs.site_id AND s.project_id = vs.project_id
JOIN metalift.technical_assignments ta ON ta.project_id = vs.project_id
WHERE ta.technician_id = :technician_id AND ta.status = 'ACTIVE'
  AND vs.technician_id = :technician_id AND vs.status = 'SCHEDULED'
  AND vs.scheduled_at >= clock_timestamp()
ORDER BY vs.scheduled_at, vs.id
LIMIT 5
"""

SQL_CONSTRUCTION_REPORTS_REQUIRED = """
SELECT count(*) AS total
FROM metalift.sites s
JOIN metalift.projects p ON p.id = s.project_id
JOIN metalift.technical_assignments ta ON ta.project_id = p.id
WHERE ta.technician_id = :technician_id AND ta.status = 'ACTIVE'
  AND p.stage = 'CONSTRUCTION_TO_OH'
  AND NOT EXISTS (
      SELECT 1 FROM metalift.construction_reports cr WHERE cr.site_id = s.id
  )
"""

SQL_INCOMPLETE_MILESTONES = """
SELECT count(*) AS total
FROM metalift.installation_milestones im
JOIN metalift.installation_plans ip ON ip.id = im.plan_id
JOIN metalift.technical_assignments ta ON ta.project_id = ip.project_id
WHERE ta.technician_id = :technician_id AND ta.status = 'ACTIVE'
  AND im.required AND im.completed_at IS NULL AND ip.completed_at IS NULL
"""

SQL_UNREAD_NOTIFICATIONS = """
SELECT count(*) AS total
FROM metalift.engineer_notifications
WHERE recipient_technician_id = :technician_id AND read_at IS NULL
"""
