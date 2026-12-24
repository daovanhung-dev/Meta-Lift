"""Các câu SQL lấy chi tiết Project công khai với Customer."""

SQL_DETAIL = """
SELECT p.id AS "projectId", p.stage, pcl.linked_at AS "linkedAt",
       COALESCE((SELECT jsonb_agg(jsonb_build_object('siteId', s.id, 'address', s.address)
                  ORDER BY s.created_at, s.id)
                 FROM metalift.sites s WHERE s.project_id = p.id), '[]'::jsonb) AS sites,
       (SELECT jsonb_build_object('displayName', tech.display_name)
        FROM metalift.technical_assignments ta
        JOIN metalift.user_accounts tech ON tech.id = ta.technician_id
        WHERE ta.project_id = p.id AND ta.status = 'ACTIVE'
        ORDER BY ta.assigned_at DESC LIMIT 1) AS "activeTechnician",
       (SELECT jsonb_build_object(
            'scheduleId', vs.id, 'siteId', vs.site_id, 'siteAddress', s.address,
            'scheduledAt', vs.scheduled_at, 'purpose', vs.purpose, 'status', vs.status)
        FROM metalift.visit_schedules vs
        JOIN metalift.sites s ON s.id = vs.site_id
        WHERE vs.project_id = p.id AND vs.status = 'SCHEDULED'
          AND vs.scheduled_at >= clock_timestamp()
        ORDER BY vs.scheduled_at, vs.id LIMIT 1) AS "nextVisit",
       (SELECT jsonb_build_object(
            'installationPlanId', ip.id, 'agreedStart', ip.agreed_start,
            'agreedDays', ip.agreed_days,
            'completedMilestoneCount',
                (SELECT count(*) FROM metalift.installation_milestones im
                 WHERE im.plan_id = ip.id AND im.required AND im.completed_at IS NOT NULL),
            'requiredMilestoneCount',
                (SELECT count(*) FROM metalift.installation_milestones im
                 WHERE im.plan_id = ip.id AND im.required),
            'completedAt', ip.completed_at)
        FROM metalift.installation_plans ip WHERE ip.project_id = p.id)
           AS "installationPlan",
       p.updated_at AS "updatedAt"
FROM metalift.project_customer_links pcl
JOIN metalift.projects p ON p.id = pcl.project_id
WHERE p.id = :project_id AND pcl.customer_account_id = :customer_id
"""
