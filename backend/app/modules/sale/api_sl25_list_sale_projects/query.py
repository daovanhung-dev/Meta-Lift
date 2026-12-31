"""Các câu SQL của API Sale."""

SQL_01 = """FROM metalift.projects p
      LEFT JOIN metalift.handover_supports hs ON hs.project_id = p.id
      LEFT JOIN LATERAL (SELECT owner_details FROM metalift.project_requests
        WHERE project_id = p.id ORDER BY submitted_at DESC LIMIT 1) pr ON TRUE
      WHERE p.sale_id = :sale_id AND (CAST(:stage AS TEXT) IS NULL OR p.stage = :stage)
        AND (CAST(:handover_status AS TEXT) IS NULL OR hs.status = :handover_status)
        AND (CAST(:q AS TEXT) IS NULL OR p.id::text ILIKE :q
             OR coalesce(pr.owner_details->>'fullName', p.owner_full_name) ILIKE :q
             OR coalesce(pr.owner_details->>'address', p.owner_address) ILIKE :q)"""

SQL_02 = """FROM metalift.projects p
      LEFT JOIN metalift.handover_supports hs ON hs.project_id = p.id
      LEFT JOIN LATERAL (SELECT id, technician_id FROM metalift.technical_assignments
        WHERE project_id = p.id AND status = 'ACTIVE' ORDER BY assigned_at DESC LIMIT 1)
        active ON TRUE
      LEFT JOIN metalift.user_accounts technician ON technician.id = active.technician_id
      LEFT JOIN LATERAL (SELECT owner_details FROM metalift.project_requests
        WHERE project_id = p.id ORDER BY submitted_at DESC LIMIT 1) pr ON TRUE
      LEFT JOIN LATERAL (SELECT id, scheduled_at, purpose, status FROM metalift.visit_schedules
        WHERE project_id = p.id AND status = 'SCHEDULED' AND scheduled_at >= clock_timestamp()
        ORDER BY scheduled_at, id LIMIT 1) schedule ON TRUE
      WHERE p.sale_id = :sale_id AND (CAST(:stage AS TEXT) IS NULL OR p.stage = :stage)
        AND (CAST(:handover_status AS TEXT) IS NULL OR hs.status = :handover_status)
        AND (CAST(:q AS TEXT) IS NULL OR p.id::text ILIKE :q
             OR coalesce(pr.owner_details->>'fullName', p.owner_full_name) ILIKE :q
             OR coalesce(pr.owner_details->>'address', p.owner_address) ILIKE :q)"""

SQL_03 = """SELECT p.id AS "projectId", p.stage,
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
          p.updated_at AS "updatedAt" """

SQL_04 = """ ORDER BY p.updated_at DESC, p.id DESC LIMIT :limit OFFSET :offset"""

SQL_05 = """SELECT count(*) AS total """
