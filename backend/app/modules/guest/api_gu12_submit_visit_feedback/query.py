"""Các câu SQL cho quyền truy cập và tạo VisitFeedback."""

SQL_VISIT = """
SELECT v.id AS "siteVisitId", v.project_id AS "projectId",
       v.technician_id AS "technicianId", a.display_name AS "customerDisplayName"
FROM metalift.site_visits v
JOIN metalift.project_customer_links pcl
  ON pcl.project_id = v.project_id AND pcl.customer_account_id = :customer_id
JOIN metalift.user_accounts a ON a.id = :customer_id AND a.role = 'CUSTOMER'
WHERE v.id = :site_visit_id AND v.project_id = :project_id
  AND v.status = 'COMPLETED' AND v.visit_recognized = TRUE
  AND v.review_status IN ('NOT_REQUIRED', 'APPROVED', 'OVERRIDDEN')
FOR UPDATE OF v
"""

SQL_INSERT = """
INSERT INTO metalift.visit_feedback
    (site_visit_id, project_id, technician_id, customer_id, customer_display_name,
     rating, comment)
VALUES
    (:site_visit_id, :project_id, :technician_id, :customer_id, :customer_display_name,
     :rating, :comment)
ON CONFLICT (customer_id, site_visit_id) DO NOTHING
RETURNING id AS "feedbackId", site_visit_id AS "siteVisitId", rating, comment,
          submitted_at AS "submittedAt"
"""


VIEW_SUBMIT_VISIT_FEEDBACK_1 = (
    "INSERT INTO metalift.audit_events\n"
    "               (actor_id, actor_role, action, entity_type, entity_id)\n"
    "               VALUES (:actor_id, 'CUSTOMER', "
    "'GUEST_VISIT_FEEDBACK_SUBMITTED',\n"
    "                       'VISIT_FEEDBACK', :entity_id)"
)
