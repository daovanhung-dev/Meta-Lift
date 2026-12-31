"""Các câu SQL của API Sale."""

SQL_01 = """FROM metalift.project_requests pr JOIN metalift.projects p ON p.id = pr.project_id
      WHERE pr.sale_id = :sale_id AND pr.status = :status
        AND (CAST(:project_id AS UUID) IS NULL OR pr.project_id = :project_id)
        AND (CAST(:from_at AS TIMESTAMPTZ) IS NULL OR pr.submitted_at >= :from_at)
        AND (CAST(:to_at AS TIMESTAMPTZ) IS NULL OR pr.submitted_at <= :to_at)"""

SQL_02 = """SELECT pr.id AS "requestId", pr.project_id AS "projectId",
          coalesce(pr.owner_details->>'fullName', p.owner_full_name) AS "ownerName",
          coalesce(pr.owner_details->>'address', p.owner_address) AS address, pr.status,
          pr.submitted_at AS "submittedAt",
          (SELECT jsonb_build_object('technicianId', ta.technician_id,
              'displayName', a.display_name) FROM metalift.technical_assignments ta
             JOIN metalift.user_accounts a ON a.id = ta.technician_id
             WHERE ta.request_id = pr.id AND ta.status = 'ACTIVE' LIMIT 1) AS "activeTechnician"
          """

SQL_03 = """ ORDER BY pr.submitted_at DESC, pr.id DESC LIMIT :limit OFFSET :offset"""

SQL_04 = """SELECT count(*) AS total """
