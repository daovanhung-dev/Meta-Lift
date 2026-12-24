"""Các câu SQL phục vụ API này."""

SQL_001 = """
        SELECT ta.id AS "assignmentId", ta.request_id AS "requestId",
            ta.project_id AS "projectId", ta.technician_id AS "technicianId",
            tech.display_name AS "technicianName", ta.assigned_by AS "assignedBy",
            ta.assigned_at AS "assignedAt", ta.status, ta.reason
        FROM metalift.technical_assignments ta
        JOIN metalift.user_accounts tech ON tech.id = ta.technician_id
        WHERE ta.project_id = :project_id AND ta.status = 'ACTIVE'
        ORDER BY ta.assigned_at DESC LIMIT 1
        """

SQL_002 = """
        SELECT id AS "scheduleId", site_id AS "siteId", project_id AS "projectId",
            technician_id AS "technicianId", scheduled_at AS "scheduledAt", purpose,
            status, replaces_schedule_id AS "replacesScheduleId"
        FROM metalift.visit_schedules
        WHERE project_id = :project_id AND status = 'SCHEDULED'
            AND scheduled_at >= clock_timestamp()
        ORDER BY scheduled_at, id LIMIT 1
        """

SQL_003 = """
        SELECT p.id AS "projectId", p.created_at AS "createdAt", p.stage,
            jsonb_build_object('saleId', p.sale_id, 'displayName', sale.display_name) AS sale,
            CASE WHEN p.owner_full_name IS NULL THEN NULL ELSE jsonb_build_object(
                'fullName', p.owner_full_name, 'phone', p.owner_phone,
                'address', p.owner_address, 'age', p.owner_age,
                'nationalId', p.owner_national_id, 'serviceName', p.owner_service_name,
                'notes', p.owner_notes) END AS "ownerDetails"
        FROM metalift.projects p JOIN metalift.user_accounts sale ON sale.id = p.sale_id
        WHERE p.id = :project_id
        """

SQL_004 = """
        SELECT id AS "siteId", address, latitude, longitude
        FROM metalift.sites WHERE project_id = :project_id ORDER BY created_at, id
        """

SQL_005 = """
        SELECT pr.id AS "requestId", pr.project_id AS "projectId",
            jsonb_build_object('saleId', pr.sale_id, 'displayName', sale.display_name) AS sale,
            coalesce(pr.owner_details->>'fullName', p.owner_full_name, '') AS "ownerName",
            coalesce(pr.owner_details->>'address', p.owner_address, '') AS address,
            pr.status, pr.submitted_at AS "submittedAt"
        FROM metalift.project_requests pr
        JOIN metalift.user_accounts sale ON sale.id = pr.sale_id
        JOIN metalift.projects p ON p.id = pr.project_id
        WHERE pr.project_id = :project_id ORDER BY pr.submitted_at DESC
        """

SQL_006 = """
        SELECT ta.id AS "assignmentId", ta.request_id AS "requestId",
            ta.project_id AS "projectId", ta.technician_id AS "technicianId",
            tech.display_name AS "technicianName", ta.assigned_by AS "assignedBy",
            ta.assigned_at AS "assignedAt", ta.status, ta.reason
        FROM metalift.technical_assignments ta
        JOIN metalift.user_accounts tech ON tech.id = ta.technician_id
        WHERE ta.project_id = :project_id ORDER BY ta.assigned_at DESC, ta.id DESC
        """
