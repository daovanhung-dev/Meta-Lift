"""Các câu SQL phục vụ API này."""

SQL_001 = """FROM metalift.visit_feedback f
        JOIN metalift.user_accounts tech ON tech.id = f.technician_id WHERE {_arg0}"""

SQL_002 = """
        SELECT f.id AS "feedbackId", f.site_visit_id AS "siteVisitId",
            f.project_id AS "projectId",
            jsonb_build_object('technicianId', f.technician_id, 'displayName', tech.display_name)
                AS technician,
            jsonb_build_object('customerId', f.customer_id, 'displayName',
                f.customer_display_name) AS customer,
            f.rating, f.comment, f.submitted_at AS "submittedAt"
        {_arg0}
        ORDER BY f.submitted_at DESC, f.id LIMIT :limit OFFSET :offset
    """

SQL_003 = """SELECT count(*) AS total {_arg0}"""
