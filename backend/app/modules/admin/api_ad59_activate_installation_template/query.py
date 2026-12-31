"""Các câu SQL của API mẫu lắp đặt."""

SQL_01 = """SELECT id, shaft_type, version, status
               FROM metalift.installation_checklist_templates
               WHERE id = :id FOR UPDATE"""

SQL_02 = """UPDATE metalift.installation_checklist_templates
               SET status = 'RETIRED'
               WHERE shaft_type = :shaft_type AND status = 'ACTIVE' AND id <> :id"""

SQL_03 = """UPDATE metalift.installation_checklist_templates
               SET status = 'ACTIVE', activated_at = clock_timestamp()
               WHERE id = :id
               RETURNING id AS "templateId", shaft_type AS "shaftType", version, status,
                         created_at AS "createdAt", activated_at AS "activatedAt" """
