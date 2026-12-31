"""Các câu SQL của API Sale."""

SQL_01 = """SELECT p.id AS "projectId", p.sale_id AS "saleId", p.stage,
          p.address_status AS "addressStatus",
          p.address_note AS "addressNote",
          coalesce(pr.owner_details->>'fullName', p.owner_full_name) AS "ownerName",
          coalesce(pr.owner_details->>'address', p.owner_address) AS address,
          CASE WHEN active.id IS NULL THEN NULL ELSE jsonb_build_object(
            'technicianId', active.technician_id, 'displayName', technician.display_name) END
            AS "activeTechnician",
          hs.status AS "handoverStatus",
          CASE WHEN schedule.id IS NULL THEN NULL ELSE jsonb_build_object(
            'scheduleId', schedule.id, 'scheduledAt', schedule.scheduled_at,
            'purpose', schedule.purpose, 'status', schedule.status) END AS "nextVisitSchedule",
          p.updated_at AS "updatedAt",
          jsonb_build_object('fullName', coalesce(pr.owner_details->>'fullName', p.owner_full_name),
            'phone', coalesce(pr.owner_details->>'phone', p.owner_phone),
            'address', coalesce(pr.owner_details->>'address', p.owner_address),
            'age', coalesce(pr.owner_details->>'age', p.owner_age::text)::integer,
            'nationalIdMasked', CASE WHEN
              coalesce(pr.owner_details->>'nationalId', p.owner_national_id)
              IS NULL THEN NULL ELSE '********' || right(
                coalesce(pr.owner_details->>'nationalId', p.owner_national_id), 4) END,
            'serviceName', coalesce(pr.owner_details->>'serviceName', p.owner_service_name),
            'notes', coalesce(pr.owner_details->>'notes', p.owner_notes)) AS "ownerDetails"
          FROM metalift.projects p
          LEFT JOIN metalift.handover_supports hs ON hs.project_id = p.id
          LEFT JOIN LATERAL (SELECT id, technician_id FROM metalift.technical_assignments
            WHERE project_id = p.id AND status = 'ACTIVE'
            ORDER BY assigned_at DESC LIMIT 1) active ON TRUE
          LEFT JOIN metalift.user_accounts technician ON technician.id = active.technician_id
          LEFT JOIN LATERAL (SELECT id, scheduled_at, purpose, status
            FROM metalift.visit_schedules WHERE project_id = p.id AND status = 'SCHEDULED'
              AND scheduled_at >= clock_timestamp()
            ORDER BY scheduled_at, id LIMIT 1) schedule ON TRUE
          LEFT JOIN LATERAL (SELECT owner_details
            FROM metalift.project_requests WHERE project_id = p.id
            ORDER BY submitted_at DESC LIMIT 1)
            pr ON TRUE WHERE p.id = :project_id AND p.sale_id = :sale_id"""

SQL_02 = """SELECT pcl.id AS "linkId", pcl.project_id AS "projectId",
          pcl.customer_account_id AS "customerAccountId",
          a.display_name AS "customerDisplayName", pcl.linked_at AS "linkedAt"
          FROM metalift.project_customer_links pcl JOIN metalift.user_accounts a
          ON a.id = pcl.customer_account_id WHERE pcl.project_id = :project_id"""

SQL_03 = """SELECT id AS "siteId", address, latitude, longitude FROM metalift.sites
WHERE project_id = :project_id ORDER BY created_at, id"""

SQL_04 = """SELECT id AS "supportId", status, started_at AS "startedAt",
          ended_at AS "endedAt" FROM metalift.handover_supports WHERE project_id = :project_id"""

SQL_05 = """SELECT id AS "contactId", technician_id AS "technicianId",
          occurred_at AS "occurredAt", connected FROM metalift.technical_contacts
          WHERE project_id = :project_id ORDER BY occurred_at DESC, id DESC LIMIT 1"""

SQL_06 = """SELECT pr.id AS "requestId", pr.project_id AS "projectId",
          coalesce(pr.owner_details->>'fullName', p.owner_full_name) AS "ownerName",
          coalesce(pr.owner_details->>'address', p.owner_address) AS address,
          pr.status, pr.submitted_at AS "submittedAt",
          (SELECT jsonb_build_object('technicianId', ta.technician_id,
              'displayName', ua.display_name) FROM metalift.technical_assignments ta
             JOIN metalift.user_accounts ua ON ua.id = ta.technician_id
             WHERE ta.request_id = pr.id AND ta.status = 'ACTIVE' LIMIT 1) AS "activeTechnician"
          FROM metalift.project_requests pr JOIN metalift.projects p ON p.id = pr.project_id
          WHERE pr.project_id = :project_id ORDER BY pr.submitted_at DESC"""
