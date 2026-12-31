"""Các câu SQL của API nghiệp vụ kỹ thuật."""

SQL_01 = """SELECT ci.id, ci.milestone_id, ci.completed_at, ci.required, ci.applicable,
                      m.plan_id, ip.project_id, ip.completed_at AS plan_completed_at
               FROM metalift.installation_checklist_items ci
               JOIN metalift.installation_milestones m ON m.id = ci.milestone_id
               JOIN metalift.installation_plans ip ON ip.id = m.plan_id
               WHERE ci.id = :item_id AND m.id = :milestone_id FOR UPDATE OF ci, m, ip"""

SQL_02 = """SELECT swe.media_ref
                   FROM metalift.site_workflow_evidence swe
                   JOIN metalift.sites s ON s.id = swe.site_id
                   WHERE s.project_id = :project_id
                     AND swe.media_ref = ANY(CAST(:refs AS text[]))"""

SQL_03 = """UPDATE metalift.installation_checklist_items
               SET completed_at = coalesce(completed_at, clock_timestamp()),
                   completed_by = coalesce(completed_by, :actor_id),
                   evidence_refs = CASE WHEN :has_evidence
                       THEN CAST(:evidence_refs AS jsonb) ELSE evidence_refs END
               WHERE id = :item_id
               RETURNING id AS "itemId", code, description, required,
                         completed_at AS "completedAt",
                         evidence_refs AS "evidenceRefs" """
