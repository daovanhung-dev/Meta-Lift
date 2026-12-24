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

SQL_LIFECYCLE_SUMMARY = """
SELECT
    (SELECT count(*) FROM metalift.site_visits v WHERE v.project_id = :project_id)
        AS "siteVisitCount",
    (SELECT max(v.visited_at) FROM metalift.site_visits v WHERE v.project_id = :project_id)
        AS "lastVisitAt",
    (SELECT count(*) FROM metalift.visit_feedback f WHERE f.project_id = :project_id)
        AS "feedbackCount",
    (SELECT avg(f.rating) FROM metalift.visit_feedback f WHERE f.project_id = :project_id)
        AS "feedbackAverage",
    (SELECT coalesce(jsonb_agg(jsonb_build_object(
        'contractId', c.id, 'requestId', c.request_id, 'status', c.status,
        'createdAt', c.created_at) ORDER BY c.created_at DESC), '[]'::jsonb)
     FROM metalift.contracts c WHERE c.project_id = :project_id) AS "contractRequestRefs"
"""

SQL_CUSTOMER_ACCESS = """
SELECT pcl.id AS "linkId", pcl.customer_id AS "customerId",
       pcl.customer_account_id AS "customerAccountId",
       account.display_name AS "displayName", account.is_active AS "accountActive",
       pcl.verified_at AS "verifiedAt", pcl.linked_at AS "linkedAt"
FROM metalift.project_customer_links pcl
JOIN metalift.user_accounts account ON account.id = pcl.customer_account_id
WHERE pcl.project_id = :project_id
"""

SQL_HANDOVER_SUPPORT = """
SELECT id AS "supportId", customer_account_id AS "customerAccountId", status,
       started_at AS "startedAt", ended_at AS "endedAt", started_by AS "startedBy",
       ended_by AS "endedBy", closing_contact_id AS "closingContactId"
FROM metalift.handover_supports WHERE project_id = :project_id
"""

SQL_RECENT_TECHNICAL_CONTACTS = """
SELECT tc.id AS "contactId", tc.customer_account_id AS "customerId",
       tc.technician_id AS "technicianId", tech.display_name AS "technicianName",
       tc.channel, tc.via_app AS "viaApp", tc.occurred_at AS "occurredAt",
       tc.connected, tc.audio_ref AS "audioRef", tc.created_at AS "createdAt"
FROM metalift.technical_contacts tc
JOIN metalift.user_accounts tech ON tech.id = tc.technician_id
WHERE tc.project_id = :project_id
ORDER BY tc.occurred_at DESC, tc.id DESC LIMIT 10
"""

SQL_CONSTRUCTION_SUMMARY = """
SELECT
    (SELECT count(*) FROM metalift.sites s WHERE s.project_id = :project_id) AS "siteCount",
    (SELECT count(*) FROM metalift.site_conditions sc WHERE sc.project_id = :project_id)
        AS "conditionCount",
    (SELECT count(*) FROM metalift.construction_reports cr WHERE cr.project_id = :project_id)
        AS "reportCount",
    (SELECT max(cr.completed_at) FROM metalift.construction_reports cr
     WHERE cr.project_id = :project_id) AS "latestReportAt",
    (SELECT count(*) > 0 AND count(*) = (
         SELECT count(*) FROM metalift.construction_reports cr
         WHERE cr.project_id = :project_id)
     FROM metalift.sites s WHERE s.project_id = :project_id) AS "allSitesReported"
"""

SQL_INSTALLATION_SUMMARY = """
SELECT ip.id AS "installationPlanId", ip.agreed_start AS "agreedStart",
       ip.agreed_days AS "agreedDays", ip.actual_start_at AS "actualStartAt",
       ip.actual_end_at AS "actualEndAt", ip.completed_at AS "completedAt",
       template.version AS "templateVersion",
       (SELECT count(*) FROM metalift.installation_milestones m WHERE m.plan_id = ip.id
          AND m.completed_at IS NOT NULL) AS "completedMilestoneCount",
       (SELECT count(*) FROM metalift.installation_milestones m WHERE m.plan_id = ip.id
          AND m.required) AS "requiredMilestoneCount",
       (SELECT count(*) FROM metalift.installation_progress_updates u WHERE u.plan_id = ip.id)
          AS "progressUpdateCount"
FROM metalift.installation_plans ip
JOIN metalift.installation_checklist_templates template ON template.id = ip.template_id
WHERE ip.project_id = :project_id
"""

SQL_MAINTENANCE_SUMMARY = """
SELECT count(*) AS "scheduleCount",
       count(*) FILTER (WHERE status = 'COMPLETED') AS "completedCount",
       min(scheduled_at) FILTER (WHERE status = 'SCHEDULED') AS "nextScheduledDate"
FROM metalift.service_schedules WHERE project_id = :project_id
"""
