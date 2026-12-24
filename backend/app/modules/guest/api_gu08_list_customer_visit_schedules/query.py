"""Các câu SQL liệt kê VisitSchedule thuộc Project đã liên kết."""

SQL_FROM = """
FROM metalift.visit_schedules vs
JOIN metalift.sites s ON s.id = vs.site_id
JOIN metalift.project_customer_links pcl ON pcl.project_id = vs.project_id
WHERE vs.project_id = :project_id AND pcl.customer_account_id = :customer_id
  AND (CAST(:site_id AS UUID) IS NULL OR vs.site_id = :site_id)
  AND (CAST(:purpose AS TEXT) IS NULL OR vs.purpose = :purpose)
  AND (CAST(:status AS TEXT) IS NULL OR vs.status = :status)
  AND (CAST(:from_at AS TIMESTAMPTZ) IS NULL OR vs.scheduled_at >= :from_at)
  AND (CAST(:to_at AS TIMESTAMPTZ) IS NULL OR vs.scheduled_at <= :to_at)
"""

SQL_ROWS = (
    """
SELECT vs.id AS "scheduleId", vs.site_id AS "siteId", s.address AS "siteAddress",
       vs.scheduled_at AS "scheduledAt", vs.purpose, vs.status
"""
    + SQL_FROM
    + """
ORDER BY vs.scheduled_at ASC, vs.id ASC LIMIT :limit OFFSET :offset
"""
)

SQL_COUNT = "SELECT count(*) AS total " + SQL_FROM
