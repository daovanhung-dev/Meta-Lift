"""Các câu SQL của API Sale."""

SQL_01 = """SELECT pr.id AS "requestId", pr.project_id AS "projectId", pr.sale_id AS "saleId",
          coalesce(pr.owner_details->>'fullName', p.owner_full_name) AS "ownerName",
          coalesce(pr.owner_details->>'address', p.owner_address) AS address,
          pr.status, pr.submitted_at AS "submittedAt",
          pr.owner_details AS "ownerDetailsRaw"
          FROM metalift.project_requests pr JOIN metalift.projects p ON p.id = pr.project_id
          WHERE pr.id = :request_id AND pr.sale_id = :sale_id"""

SQL_02 = """SELECT pcl.id AS "linkId", pcl.project_id AS "projectId",
          pcl.customer_account_id AS "customerAccountId",
          a.display_name AS "customerDisplayName", pcl.linked_at AS "linkedAt"
          FROM metalift.project_customer_links pcl
          JOIN metalift.user_accounts a ON a.id = pcl.customer_account_id
          WHERE pcl.project_id = :project_id"""

SQL_03 = """SELECT ta.technician_id AS "technicianId", a.display_name AS "displayName"
          FROM metalift.technical_assignments ta JOIN metalift.user_accounts a
          ON a.id = ta.technician_id WHERE ta.request_id = :request_id AND ta.status = 'ACTIVE'
          ORDER BY ta.assigned_at DESC LIMIT 1"""
