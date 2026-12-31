"""Các câu SQL của API nghiệp vụ kỹ thuật."""

SQL_01 = """SELECT id, project_id, completed_at FROM metalift.installation_plans
               WHERE id = :plan_id FOR UPDATE"""

SQL_02 = """SELECT count(*) AS total FROM metalift.installation_milestones
               WHERE plan_id = :plan_id AND required AND completed_at IS NULL"""

SQL_03 = """UPDATE metalift.installation_plans
               SET actual_end_at = clock_timestamp(), completed_at = clock_timestamp(),
                   completed_by = :completed_by, updated_at = clock_timestamp()
               WHERE id = :plan_id
               RETURNING id AS "installationPlanId", project_id AS "projectId",
                         agreed_start AS "agreedStart", agreed_days AS "agreedDays",
                         completed_at AS "completedAt",
                         (SELECT count(*) FROM metalift.installation_milestones im
                          WHERE im.plan_id = :plan_id AND im.required
                            AND im.completed_at IS NOT NULL) AS "completedMilestoneCount",
                         (SELECT count(*) FROM metalift.installation_milestones im
                          WHERE im.plan_id = :plan_id AND im.required)
                            AS "requiredMilestoneCount" """

SQL_04 = """UPDATE metalift.projects p SET stage = 'COMPLETED'
               WHERE p.id = :project_id AND NOT EXISTS (
                 SELECT 1 FROM metalift.site_workflows sw
                 WHERE sw.project_id = p.id AND sw.service_accepted_at IS NULL
               )"""
