"""Các câu SQL của API mẫu lắp đặt."""

SQL_01 = """SELECT id AS "templateId", shaft_type AS "shaftType", version, status,
                          created_at AS "createdAt", activated_at AS "activatedAt"
                   FROM metalift.installation_checklist_templates
                   WHERE shaft_type = :shaft_type AND status = 'ACTIVE' LIMIT 1"""

SQL_02 = """SELECT id AS "templateId"
                   FROM metalift.installation_checklist_templates
                   WHERE shaft_type = :shaft_type AND version = :version LIMIT 1"""

SQL_03 = """UPDATE metalift.installation_checklist_templates
                       SET status = 'ACTIVE', activated_at = clock_timestamp()
                       WHERE id = :id
                       RETURNING id AS "templateId", shaft_type AS "shaftType", version, status,
                                 created_at AS "createdAt", activated_at AS "activatedAt" """
