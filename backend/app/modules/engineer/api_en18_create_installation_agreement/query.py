"""Các câu SQL của API nghiệp vụ kỹ thuật."""

SQL_01 = """SELECT stage FROM metalift.projects WHERE id = :project_id FOR UPDATE"""

SQL_02 = """SELECT max(current_step) AS max_step
                   FROM metalift.site_workflows WHERE project_id = :project_id"""

SQL_03 = """UPDATE metalift.projects SET stage = 'INSTALLATION' WHERE id = :project_id"""

SQL_04 = """SELECT id AS "installationPlanId", project_id AS "projectId",
                      template_id, completed_at
               FROM metalift.installation_plans
               WHERE project_id = :project_id FOR UPDATE"""

SQL_05 = """UPDATE metalift.installation_plans
                   SET agreed_start = :agreed_start, agreed_days = :agreed_days,
                       updated_at = clock_timestamp()
                   WHERE id = :plan_id
                   RETURNING id AS "installationPlanId", project_id AS "projectId",
                             agreed_start AS "agreedStart", agreed_days AS "agreedDays",
                             completed_at AS "completedAt", updated_at AS "updatedAt" """

SQL_06 = """SELECT count(*) FILTER (WHERE required AND completed_at IS NOT NULL)
                          AS "completedMilestoneCount",
                          count(*) FILTER (WHERE required) AS "requiredMilestoneCount"
                   FROM metalift.installation_milestones WHERE plan_id = :plan_id"""

SQL_07 = """SELECT t.id AS template_id, t.version, t.shaft_type
               FROM metalift.project_installation_template_assignments a
               JOIN metalift.installation_checklist_templates t ON t.id = a.template_id
               WHERE a.project_id = :project_id AND t.status = 'ACTIVE' FOR SHARE OF t"""

SQL_08 = """SELECT elevator_type FROM metalift.site_workflows
                   WHERE project_id = :project_id AND elevator_type IS NOT NULL
                   ORDER BY created_at ASC LIMIT 1"""

SQL_09 = """SELECT id AS template_id, version, shaft_type
                       FROM metalift.installation_checklist_templates
                       WHERE status = 'ACTIVE' AND shaft_type = :shaft_type
                       ORDER BY activated_at DESC NULLS LAST, created_at DESC LIMIT 1 FOR SHARE"""

SQL_10 = """SELECT id AS template_id, version, shaft_type
                       FROM metalift.installation_checklist_templates
                       WHERE status = 'ACTIVE'
                       ORDER BY activated_at DESC NULLS LAST, created_at DESC LIMIT 2 FOR SHARE"""

SQL_11 = """INSERT INTO metalift.project_installation_template_assignments
                       (project_id, template_id, assigned_by)
                       VALUES (:project_id, :template_id, :actor_id)
                       ON CONFLICT (project_id) DO NOTHING"""

SQL_12 = """SELECT count(*) AS milestone_count,
                      count(*) FILTER (WHERE m.required AND NOT EXISTS (
                          SELECT 1 FROM metalift.installation_template_items i
                          WHERE i.milestone_template_id = m.id
                      )) AS incomplete_required_milestones
               FROM metalift.installation_template_milestones m
               WHERE m.template_id = :template_id"""

SQL_13 = """INSERT INTO metalift.installation_plans
               (project_id, template_id, agreed_start, agreed_days, created_by)
               VALUES (:project_id, :template_id, :agreed_start, :agreed_days, :actor_id)
               RETURNING id AS "installationPlanId", project_id AS "projectId",
                         agreed_start AS "agreedStart", agreed_days AS "agreedDays",
                         created_at AS "createdAt" """

SQL_14 = """SELECT m.id AS template_milestone_id, m.code, m.name, m.sequence,
                      m.required, m.scope_label
               FROM metalift.installation_template_milestones m
               WHERE m.template_id = :template_id ORDER BY m.sequence, m.id"""

SQL_15 = """INSERT INTO metalift.installation_milestones
                   (plan_id, template_milestone_id, code, name, sequence, required, scope_label)
                   VALUES (:plan_id, :template_id, :code, :name, :sequence, :required, :scope)
                   RETURNING id"""

SQL_16 = """SELECT id, code, description, sequence, required
                   FROM metalift.installation_template_items
                   WHERE milestone_template_id = :milestone_template_id ORDER BY sequence, id"""

SQL_17 = """INSERT INTO metalift.installation_checklist_items
                       (milestone_id, template_item_id, code, description, sequence, required)
                       VALUES (:milestone_id, :template_item_id, :code, :description,
                               :sequence, :required)"""

SQL_18 = """SELECT count(*) FILTER (WHERE required AND completed_at IS NOT NULL)
                      AS "completedMilestoneCount",
                      count(*) FILTER (WHERE required) AS "requiredMilestoneCount"
               FROM metalift.installation_milestones WHERE plan_id = :plan_id"""
