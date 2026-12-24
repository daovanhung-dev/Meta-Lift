"""Các câu SQL liệt kê SiteVisit đã hoàn tất cho Customer."""

SQL_FROM = """
FROM metalift.site_visits v
JOIN metalift.visit_schedules vs ON vs.id = v.schedule_id
JOIN metalift.sites s ON s.id = v.site_id
JOIN metalift.project_customer_links pcl ON pcl.project_id = v.project_id
WHERE v.project_id = :project_id AND pcl.customer_account_id = :customer_id
  AND v.status = 'COMPLETED' AND v.visit_recognized
  AND v.review_status IN ('NOT_REQUIRED', 'APPROVED', 'OVERRIDDEN')
  AND (CAST(:site_id AS UUID) IS NULL OR v.site_id = :site_id)
  AND (CAST(:purpose AS TEXT) IS NULL OR vs.purpose = :purpose)
  AND (CAST(:from_at AS TIMESTAMPTZ) IS NULL OR v.visited_at >= :from_at)
  AND (CAST(:to_at AS TIMESTAMPTZ) IS NULL OR v.visited_at <= :to_at)
"""

SQL_ROWS = (
    """
SELECT v.id AS "siteVisitId", v.schedule_id AS "scheduleId", v.site_id AS "siteId",
       s.address AS "siteAddress", vs.purpose, v.visited_at AS "visitedAt",
       'COMPLETED'::text AS status,
       (SELECT jsonb_build_object('feedbackId', f.id, 'rating', f.rating,
                                  'submittedAt', f.submitted_at)
        FROM metalift.visit_feedback f
        WHERE f.site_visit_id = v.id AND f.customer_id = :customer_id
        ORDER BY f.submitted_at DESC, f.id DESC LIMIT 1) AS "myFeedback"
"""
    + SQL_FROM
    + """
ORDER BY v.visited_at DESC, v.id DESC LIMIT :limit OFFSET :offset
"""
)

SQL_COUNT = "SELECT count(*) AS total " + SQL_FROM
