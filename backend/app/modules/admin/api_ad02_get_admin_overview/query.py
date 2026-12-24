"""Các câu SQL phục vụ API này."""

SQL_001 = """
        SELECT
            (SELECT count(*) FROM metalift.contract_creation_requests
                WHERE status = 'PENDING') AS contracts,
            (SELECT count(*) FROM metalift.project_requests WHERE status = 'SUBMITTED') AS projects,
            (SELECT count(*) FROM metalift.schedule_change_requests
                WHERE status = 'PENDING') AS schedules,
            (SELECT count(*) FROM metalift.site_visits
                WHERE review_status = 'PENDING'
                    AND (gps_status = 'MISSING' OR distance_meters > :gps_threshold)) AS locations,
            (SELECT count(*) FROM metalift.ai_instruction_requests
                WHERE status = 'WAITING') AS instructions,
            (SELECT count(*) FROM metalift.admin_notifications
                WHERE recipient_admin_id = :admin_id AND read_at IS NULL) AS notifications,
            (SELECT count(*) FROM metalift.user_accounts
                WHERE role = 'SALE' AND is_active) AS active_sales,
            (SELECT count(*) FROM metalift.leads) AS total_leads,
            (SELECT jsonb_build_object(
                'HOT', count(*) FILTER (WHERE potential = 'HOT'),
                'WARM', count(*) FILTER (WHERE potential = 'WARM'),
                'COOL', count(*) FILTER (WHERE potential = 'COOL'),
                'COLD', count(*) FILTER (WHERE potential = 'COLD'),
                'UNKNOWN', count(*) FILTER (WHERE COALESCE(potential, 'UNKNOWN') = 'UNKNOWN'),
                'NOT_INTERESTED', count(*) FILTER (WHERE potential = 'NOT_INTERESTED'))
             FROM (
                SELECT l.id, COALESCE((SELECT ci.potential
                    FROM metalift.customer_insights ci WHERE ci.lead_id = l.id
                    ORDER BY ci.analyzed_at DESC, ci.id DESC LIMIT 1), l.initial_potential)
                    AS potential
                FROM metalift.leads l
             ) lead_potential) AS lead_potential_distribution,
            (SELECT jsonb_build_object(
                'saleActive', count(*) FILTER (WHERE role = 'SALE' AND is_active),
                'saleInactive', count(*) FILTER (WHERE role = 'SALE' AND NOT is_active),
                'technicianActive', count(*) FILTER (WHERE role = 'TECHNICIAN' AND is_active),
                'technicianInactive', count(*) FILTER (WHERE role = 'TECHNICIAN' AND NOT is_active))
             FROM metalift.user_accounts WHERE role IN ('SALE', 'TECHNICIAN')) AS employees,
            (SELECT jsonb_build_object(
                'HANDOVER', count(*) FILTER (WHERE stage = 'HANDOVER'),
                'INITIAL_SURVEY', count(*) FILTER (WHERE stage = 'INITIAL_SURVEY'),
                'CONSTRUCTION_TO_OH', count(*) FILTER (WHERE stage = 'CONSTRUCTION_TO_OH'),
                'INSTALLATION', count(*) FILTER (WHERE stage = 'INSTALLATION'),
                'COMPLETED', count(*) FILTER (WHERE stage = 'COMPLETED'))
             FROM metalift.projects) AS project_stage_distribution,
            (SELECT count(*) FROM metalift.projects WHERE stage <> 'COMPLETED') AS active_projects,
            (SELECT count(DISTINCT vs.project_id) FROM metalift.visit_schedules vs
             WHERE vs.status = 'SCHEDULED' AND vs.scheduled_at < clock_timestamp()
               AND NOT EXISTS (SELECT 1 FROM metalift.site_visits v WHERE v.schedule_id = vs.id))
                AS overdue_projects,
            (SELECT count(*) FROM metalift.visit_schedules vs
             WHERE vs.status = 'SCHEDULED' AND vs.scheduled_at >= clock_timestamp())
                AS upcoming_schedules,
            (SELECT count(*) FROM metalift.visit_schedules vs
             WHERE vs.status = 'SCHEDULED' AND vs.scheduled_at < clock_timestamp()
               AND NOT EXISTS (SELECT 1 FROM metalift.site_visits v WHERE v.schedule_id = vs.id))
                AS overdue_schedules,
            (SELECT count(*) FROM metalift.leads l
             WHERE NOT EXISTS (SELECT 1 FROM metalift.lead_communications c WHERE c.lead_id = l.id))
                AS uncontacted_leads,
            (SELECT count(*) FROM metalift.lead_follow_ups
             WHERE status = 'SCHEDULED' AND scheduled_at < clock_timestamp()) AS overdue_follow_ups,
            (SELECT count(*) FROM metalift.contracts WHERE status = 'SIGNED') AS signed_contracts,
            (SELECT count(DISTINCT lead_id) FROM metalift.contracts WHERE status = 'SIGNED')
                AS converted_leads,
            (SELECT jsonb_build_object(
                'customerCount', count(*),
                'linkedAccountCount', count(*) FILTER (WHERE customer_account_id IS NOT NULL),
                'activeAccountCount', count(*) FILTER (
                    WHERE account.is_active AND customer_account_id IS NOT NULL))
             FROM metalift.customers customer
             LEFT JOIN metalift.user_accounts account
               ON account.id = customer.customer_account_id) AS customer_summary,
            (SELECT jsonb_build_object(
                'siteCount', count(*),
                'conditionCount', (SELECT count(*) FROM metalift.site_conditions),
                'reportCount', (SELECT count(*) FROM metalift.construction_reports),
                'sitesAwaitingReport', (SELECT count(*) FROM metalift.sites site
                    WHERE NOT EXISTS (SELECT 1 FROM metalift.construction_reports report
                                      WHERE report.site_id = site.id)))
             FROM metalift.sites) AS construction_summary,
            (SELECT jsonb_build_object(
                'planCount', count(*),
                'completedCount', count(*) FILTER (WHERE completed_at IS NOT NULL),
                'inProgressCount', count(*) FILTER (WHERE completed_at IS NULL),
                'projectsWithoutConfiguredChecklist', (SELECT count(*) FROM metalift.projects p
                    WHERE p.stage = 'INSTALLATION' AND NOT EXISTS (
                        SELECT 1 FROM metalift.project_installation_template_assignments a
                        WHERE a.project_id = p.id)))
             FROM metalift.installation_plans) AS installation_summary,
            (SELECT jsonb_build_object(
                'scheduleCount', count(*),
                'overdueCount', count(*) FILTER (
                    WHERE status = 'SCHEDULED'
                      AND scheduled_at < (clock_timestamp() AT TIME ZONE :business_timezone)::date),
                'pendingReminderCount', (SELECT count(*) FROM metalift.service_reminder_outbox
                    WHERE status = 'PENDING'),
                'sentReminderCount', (SELECT count(*) FROM metalift.service_reminder_outbox
                    WHERE status = 'SENT'))
             FROM metalift.service_schedules) AS maintenance_summary,
            (SELECT jsonb_build_object(
                'PENDING', count(*) FILTER (WHERE status = 'PENDING'),
                'PROCESSING', count(*) FILTER (WHERE status = 'PROCESSING'),
                'SUCCEEDED', count(*) FILTER (WHERE status = 'SUCCEEDED'),
                'FAILED', count(*) FILTER (WHERE status = 'FAILED'),
                'CANCELLED', count(*) FILTER (WHERE status = 'CANCELLED'))
             FROM metalift.ai_instruction_executions) AS ai_execution_status,
            (SELECT jsonb_build_object(
                'PENDING', count(*) FILTER (WHERE status = 'PENDING'),
                'ACKNOWLEDGED', count(*) FILTER (WHERE status = 'ACKNOWLEDGED'))
             FROM metalift.ai_instruction_outbox) AS instruction_outbox_status,
            clock_timestamp() AS as_of
        """
