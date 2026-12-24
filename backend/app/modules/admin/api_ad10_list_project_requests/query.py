"""Các câu SQL phục vụ API này."""

SQL_001 = """FROM metalift.project_requests pr
        JOIN metalift.user_accounts sale ON sale.id = pr.sale_id
        WHERE {_arg0}"""

SQL_002 = """
        SELECT pr.id AS "requestId", pr.project_id AS "projectId",
            jsonb_build_object('saleId', pr.sale_id, 'displayName', sale.display_name) AS sale,
            coalesce(pr.owner_details->>'fullName', '') AS "ownerName",
            coalesce(pr.owner_details->>'address', '') AS address,
            pr.status, pr.submitted_at AS "submittedAt"
        {_arg0} ORDER BY pr.submitted_at DESC, pr.id LIMIT :limit OFFSET :offset
    """

SQL_003 = """SELECT count(*) AS total {_arg0}"""
