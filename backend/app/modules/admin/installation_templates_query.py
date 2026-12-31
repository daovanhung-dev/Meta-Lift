"""Các câu SQL dùng chung theo nghiệp vụ."""

SQL_INSERT_TEMPLATE_1 = (
    "UPDATE metalift.installation_checklist_templates\n"
    "               SET status = 'RETIRED'\n"
    "               WHERE shaft_type = :shaft_type AND status = 'ACTIVE'"
)


SQL_INSERT_TEMPLATE_2 = (
    "INSERT INTO metalift.installation_checklist_templates\n"
    "           (shaft_type, version, status, created_by, activated_at)\n"
    "           VALUES (:shaft_type, :version, :status, :created_by,\n"
    "                   CASE WHEN :activate_now THEN clock_timestamp() "
    "ELSE NULL END)\n"
    '           RETURNING id AS "templateId", shaft_type AS "shaftType", '
    "version, status,\n"
    '                     created_at AS "createdAt", activated_at AS '
    '"activatedAt" '
)


SQL_INSERT_TEMPLATE_3 = (
    "INSERT INTO metalift.installation_template_milestones\n"
    "               (template_id, code, name, sequence, required, "
    "scope_label)\n"
    "               VALUES (:template_id, :code, :name, :sequence, "
    ":required, :scope_label)\n"
    "               RETURNING id"
)


SQL_INSERT_TEMPLATE_4 = (
    "INSERT INTO metalift.installation_template_items\n"
    "                   (milestone_template_id, code, description, "
    "sequence, required)\n"
    "                   VALUES (:milestone_id, :code, :description, "
    ":sequence, :required)"
)
