"""Truy vấn InstallationPlan, checklist và nhật ký tiến độ."""

SQL_PLAN = """
SELECT ip.id AS "installationPlanId", ip.project_id AS "projectId",
       ip.agreed_start AS "agreedStart", ip.agreed_days AS "agreedDays",
       ip.completed_at AS "completedAt", ict.version AS "checklistTemplateVersion",
       (SELECT count(*) FROM metalift.installation_milestones im
        WHERE im.plan_id = ip.id AND im.required AND im.completed_at IS NOT NULL)
         AS "completedMilestoneCount",
       (SELECT count(*) FROM metalift.installation_milestones im
        WHERE im.plan_id = ip.id AND im.required) AS "requiredMilestoneCount"
FROM metalift.installation_plans ip
JOIN metalift.installation_checklist_templates ict ON ict.id = ip.template_id
WHERE ip.project_id = :project_id
"""

SQL_MILESTONES = """
SELECT im.id AS "milestoneId", im.site_id AS "siteId", im.scope_label AS "scopeLabel",
       im.name, im.required, im.completed_at AS "completedAt",
       coalesce((SELECT jsonb_agg(jsonb_build_object(
           'itemId', ci.id, 'code', ci.code, 'description', ci.description,
           'required', ci.required, 'completedAt', ci.completed_at,
           'evidenceRefs', ci.evidence_refs)
           ORDER BY ci.sequence, ci.id)
           FROM metalift.installation_checklist_items ci WHERE ci.milestone_id = im.id),
           '[]'::jsonb) AS "checklistItems"
FROM metalift.installation_milestones im
JOIN metalift.installation_plans ip ON ip.id = im.plan_id
WHERE ip.project_id = :project_id
ORDER BY im.sequence, im.id
"""

SQL_PROGRESS_UPDATES = """
SELECT id AS "progressUpdateId", details, recorded_at AS "recordedAt",
       technician_id AS "technicianId"
FROM metalift.installation_progress_updates
WHERE plan_id = :plan_id
ORDER BY recorded_at DESC, id DESC
"""
