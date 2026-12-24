"""Các câu SQL phục vụ API này."""

SQL_001 = """
        SELECT c.id AS "requestId", c.lead_id AS "leadId",
            jsonb_build_object('saleId', c.sale_id, 'displayName', a.display_name) AS sale,
            c.customer_name AS "customerName",
            concat('********', right(c.national_id, 4)) AS "nationalIdMasked",
            c.service_name AS "serviceName", c.status,
            c.submitted_at AS "submittedAt"
        FROM metalift.contract_creation_requests c
        JOIN metalift.user_accounts a ON a.id = c.sale_id
        WHERE c.id = :request_id
        """

SQL_002 = """FROM metalift.contract_creation_requests c
        JOIN metalift.user_accounts a ON a.id = c.sale_id WHERE {_arg0}"""

SQL_003 = """
        SELECT c.id AS "requestId", c.lead_id AS "leadId",
            jsonb_build_object('saleId', c.sale_id, 'displayName', a.display_name) AS sale,
            c.customer_name AS "customerName",
            concat('********', right(c.national_id, 4)) AS "nationalIdMasked",
            c.service_name AS "serviceName", c.status,
            c.submitted_at AS "submittedAt"
        {_arg0} ORDER BY c.submitted_at DESC, c.id LIMIT :limit OFFSET :offset
    """

SQL_004 = """SELECT count(*) AS total {_arg0}"""
