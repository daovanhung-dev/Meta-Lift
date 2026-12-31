"""Các câu SQL của API mẫu lắp đặt."""

SQL_01 = """SELECT id FROM metalift.projects WHERE id = :project_id FOR UPDATE"""

SQL_02 = """SELECT id FROM metalift.installation_plans WHERE project_id = :project_id"""

SQL_03 = """SELECT id AS "templateId", shaft_type AS "shaftType", version
               FROM metalift.installation_checklist_templates
               WHERE id = :template_id AND status = 'ACTIVE' FOR SHARE"""

SQL_04 = """INSERT INTO metalift.project_installation_template_assignments
               (project_id, template_id, assigned_by)
               VALUES (:project_id, :template_id, :actor_id)
               ON CONFLICT (project_id) DO UPDATE
               SET template_id = EXCLUDED.template_id,
                   assigned_by = EXCLUDED.assigned_by,
                   assigned_at = clock_timestamp()"""
