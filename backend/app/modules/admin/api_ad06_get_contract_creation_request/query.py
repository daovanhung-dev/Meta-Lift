"""Các câu SQL phục vụ API này."""

SQL_001 = """
        SELECT c.id AS "requestId", c.lead_id AS "leadId",
            jsonb_build_object('saleId', c.sale_id, 'displayName', a.display_name) AS sale,
            c.customer_name AS "customerName",
            concat('********', right(c.national_id, 4)) AS "nationalIdMasked",
            c.service_name AS "serviceName", c.status,
            c.submitted_at AS "submittedAt",
            jsonb_build_object('fullName', c.customer_name, 'age', c.customer_age,
                'nationalId', c.national_id, 'address', c.customer_address,
                'serviceName', c.service_name) AS customer,
            jsonb_build_object('decision', c.decision, 'reason', c.reason,
                'decidedBy', c.decided_by, 'decidedAt', c.decided_at) AS decision
        FROM metalift.contract_creation_requests c
        JOIN metalift.user_accounts a ON a.id = c.sale_id
        WHERE c.id = :request_id
        """
