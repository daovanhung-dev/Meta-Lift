"""Các câu SQL của API mẫu lắp đặt."""

SQL_01 = """SELECT t.id AS "templateId", t.shaft_type AS "shaftType", t.version,
                  t.status, t.created_at AS "createdAt", t.activated_at AS "activatedAt",
                  (SELECT count(*) FROM metalift.installation_template_milestones m
                   WHERE m.template_id = t.id) AS "milestoneCount",
                  (SELECT count(*) FROM metalift.installation_template_items i
                   JOIN metalift.installation_template_milestones m
                     ON m.id = i.milestone_template_id
                   WHERE m.template_id = t.id) AS "itemCount"
           FROM metalift.installation_checklist_templates t
           WHERE (:include_all = TRUE OR t.status = 'ACTIVE')
           ORDER BY t.shaft_type, CASE t.status WHEN 'ACTIVE' THEN 0 WHEN 'DRAFT' THEN 1 ELSE 2 END,
                    t.created_at DESC"""
