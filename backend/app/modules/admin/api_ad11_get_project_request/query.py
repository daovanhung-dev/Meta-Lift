"""Các câu SQL phục vụ API này."""

SQL_001 = """
        SELECT pr.id AS "requestId", pr.project_id AS "projectId",
            jsonb_build_object('saleId', pr.sale_id, 'displayName', sale.display_name) AS sale,
            coalesce(pr.owner_details->>'fullName', '') AS "ownerName",
            coalesce(pr.owner_details->>'address', '') AS address,
            pr.status, pr.submitted_at AS "submittedAt",
            pr.owner_details AS "ownerDetails"
        FROM metalift.project_requests pr
        JOIN metalift.user_accounts sale ON sale.id = pr.sale_id
        WHERE pr.id = :request_id
        """

SQL_002 = """
        SELECT ta.id AS "assignmentId", ta.request_id AS "requestId",
            ta.project_id AS "projectId", ta.technician_id AS "technicianId",
            tech.display_name AS "technicianName", ta.assigned_by AS "assignedBy",
            ta.assigned_at AS "assignedAt", ta.status, ta.reason
        FROM metalift.technical_assignments ta
        JOIN metalift.user_accounts tech ON tech.id = ta.technician_id
        WHERE ta.request_id = :request_id AND ta.status = 'ACTIVE'
        ORDER BY ta.assigned_at DESC LIMIT 1
        """
