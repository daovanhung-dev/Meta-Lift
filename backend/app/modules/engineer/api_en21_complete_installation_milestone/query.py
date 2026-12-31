"""Các câu SQL của API nghiệp vụ kỹ thuật."""

SQL_01 = """SELECT m.id, m.plan_id, m.template_milestone_id, m.site_id,
                      m.scope_label, m.required, ip.project_id,
                      ip.completed_at AS plan_completed_at, m.completed_at, m.name
               FROM metalift.installation_milestones m
               JOIN metalift.installation_plans ip ON ip.id = m.plan_id
               WHERE m.id = :milestone_id FOR UPDATE OF m, ip"""

SQL_02 = """SELECT count(*) AS total FROM metalift.installation_checklist_items
               WHERE milestone_id = :milestone_id AND required AND applicable
                 AND completed_at IS NULL"""

SQL_03 = """UPDATE metalift.installation_milestones
               SET completed_at = coalesce(completed_at, clock_timestamp()),
                   completed_by = coalesce(completed_by, :actor_id)
               WHERE id = :milestone_id
               RETURNING id AS "milestoneId", name, completed_at AS "completedAt" """

SQL_04 = """SELECT id AS "itemId", code, description, required,
                      completed_at AS "completedAt"
               FROM metalift.installation_checklist_items
               WHERE milestone_id = :milestone_id ORDER BY sequence, id"""
