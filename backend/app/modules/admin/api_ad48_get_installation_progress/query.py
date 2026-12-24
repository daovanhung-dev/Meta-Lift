"""Truy vấn kế hoạch, milestone và checklist lắp đặt."""

SQL_SITE = """
SELECT p.id AS "projectId", s.id AS "siteId", p.stage AS "projectStage"
FROM metalift.projects p JOIN metalift.sites s ON s.project_id = p.id
WHERE p.id = :project_id AND s.id = :site_id
"""
SQL_TEMPLATE_ASSIGNMENT = """
SELECT t.id AS "templateId", t.shaft_type AS "shaftType", t.version
FROM metalift.project_installation_template_assignments a
JOIN metalift.installation_checklist_templates t ON t.id = a.template_id
WHERE a.project_id = :project_id
"""
SQL_ACTIVE_TEMPLATE_COUNT = """
SELECT count(*) AS total FROM metalift.installation_checklist_templates WHERE status = 'ACTIVE'
"""
SQL_PLAN = """
SELECT ip.id AS "installationPlanId", ip.project_id AS "projectId",
       ip.agreed_start AS "plannedStartAt", ip.agreed_days AS "agreedDays",
       ip.actual_start_at AS "actualStartAt", ip.actual_end_at AS "actualEndAt",
       ip.completed_at AS "completedAt", t.shaft_type AS "shaftType",
       t.version AS "templateVersion",
       (SELECT count(*) FROM metalift.installation_milestones m
        WHERE m.plan_id = ip.id AND m.required) AS "requiredMilestoneCount",
       (SELECT count(*) FROM metalift.installation_milestones m
        WHERE m.plan_id = ip.id AND m.required AND m.completed_at IS NOT NULL)
         AS "completedMilestoneCount",
       COALESCE((SELECT jsonb_agg(jsonb_build_object(
           'milestoneId', m.id, 'siteId', m.site_id, 'name', m.name,
           'sequence', m.sequence, 'required', m.required, 'completedAt', m.completed_at,
           'checklistItems', (SELECT COALESCE(jsonb_agg(jsonb_build_object(
               'itemId', ci.id, 'code', ci.code, 'label', ci.description,
               'required', ci.required, 'applicable', ci.applicable, 'status',
               CASE WHEN ci.completed_at IS NULL THEN 'PENDING' ELSE 'COMPLETED' END,
               'value', ci.value, 'unit', ci.unit, 'completedBy', ci.completed_by,
               'completedAt', ci.completed_at, 'evidenceRefs', ci.evidence_refs)
               ORDER BY ci.sequence, ci.id), '[]'::jsonb)
             FROM metalift.installation_checklist_items ci WHERE ci.milestone_id = m.id))
           ORDER BY m.sequence, m.id)
           FROM metalift.installation_milestones m WHERE m.plan_id = ip.id), '[]'::jsonb)
           AS milestones,
       COALESCE((SELECT jsonb_agg(jsonb_build_object('progressUpdateId', pu.id,
           'details', pu.details, 'recordedAt', pu.recorded_at, 'technicianId', pu.technician_id)
           ORDER BY pu.recorded_at DESC, pu.id DESC)
        FROM (SELECT * FROM metalift.installation_progress_updates
              WHERE plan_id = ip.id ORDER BY recorded_at DESC, id DESC LIMIT 50) pu), '[]'::jsonb)
           AS "progressUpdates"
FROM metalift.installation_plans ip
JOIN metalift.installation_checklist_templates t ON t.id = ip.template_id
WHERE ip.project_id = :project_id
"""
