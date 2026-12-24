"""Các câu SQL liệt kê Project được liên kết với Customer."""

SQL_FROM = """
FROM metalift.project_customer_links pcl
JOIN metalift.projects p ON p.id = pcl.project_id
WHERE pcl.customer_account_id = :customer_id
  AND (CAST(:stage AS TEXT) IS NULL OR p.stage = :stage)
"""

SQL_ROWS = (
    """
SELECT p.id AS "projectId", p.stage,
       (SELECT count(*) FROM metalift.sites s WHERE s.project_id = p.id) AS "siteCount",
       (SELECT jsonb_build_object('displayName', tech.display_name)
        FROM metalift.technical_assignments ta
        JOIN metalift.user_accounts tech ON tech.id = ta.technician_id
        WHERE ta.project_id = p.id AND ta.status = 'ACTIVE'
        ORDER BY ta.assigned_at DESC LIMIT 1) AS "activeTechnician",
       (SELECT jsonb_build_object(
            'scheduleId', vs.id, 'siteId', vs.site_id, 'siteAddress', s.address,
            'scheduledAt', vs.scheduled_at, 'purpose', vs.purpose, 'status', vs.status)
        FROM metalift.visit_schedules vs
        JOIN metalift.sites s ON s.id = vs.site_id
        WHERE vs.project_id = p.id AND vs.status = 'SCHEDULED'
          AND vs.scheduled_at >= clock_timestamp()
        ORDER BY vs.scheduled_at, vs.id LIMIT 1) AS "nextVisit",
       p.updated_at AS "updatedAt"
"""
    + SQL_FROM
    + """
ORDER BY p.created_at DESC, p.id DESC LIMIT :limit OFFSET :offset
"""
)

SQL_COUNT = "SELECT count(*) AS total " + SQL_FROM
