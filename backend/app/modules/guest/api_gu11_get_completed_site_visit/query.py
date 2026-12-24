"""Các câu SQL lấy SiteVisit và feedback riêng của Customer."""

SQL_DETAIL = """
SELECT v.id AS "siteVisitId", v.schedule_id AS "scheduleId", v.site_id AS "siteId",
       v.project_id AS "projectId", s.address AS "siteAddress", vs.purpose,
       v.visited_at AS "visitedAt", 'COMPLETED'::text AS status,
       tech.display_name AS "technicianDisplayName",
       (SELECT jsonb_build_object('feedbackId', f.id, 'siteVisitId', f.site_visit_id,
                                  'rating', f.rating, 'comment', f.comment,
                                  'submittedAt', f.submitted_at)
        FROM metalift.visit_feedback f
        WHERE f.site_visit_id = v.id AND f.customer_id = :customer_id
        ORDER BY f.submitted_at DESC, f.id DESC LIMIT 1) AS "myFeedback"
FROM metalift.site_visits v
JOIN metalift.visit_schedules vs ON vs.id = v.schedule_id
JOIN metalift.sites s ON s.id = v.site_id
JOIN metalift.user_accounts tech ON tech.id = v.technician_id
JOIN metalift.project_customer_links pcl
  ON pcl.project_id = v.project_id AND pcl.customer_account_id = :customer_id
WHERE v.id = :site_visit_id AND v.project_id = :project_id
  AND v.status = 'COMPLETED' AND v.visit_recognized
  AND v.review_status IN ('NOT_REQUIRED', 'APPROVED', 'OVERRIDDEN')
"""
