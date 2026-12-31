"""Các câu SQL phục vụ API."""

VIEW_LINK_CUSTOMER_ACCOUNT_1 = (
    "SELECT p.id, p.customer_id, c.phone, p.address_status\n"
    "           FROM metalift.projects p JOIN metalift.customers c ON c.id "
    "= p.customer_id\n"
    "           WHERE p.id = :project_id AND p.sale_id = :sale_id FOR "
    "UPDATE OF p"
)


VIEW_LINK_CUSTOMER_ACCOUNT_2 = (
    "SELECT id, display_name, role, is_active, phone, phone_verified_at\n"
    "           FROM metalift.user_accounts\n"
    "           WHERE id = :account_id FOR UPDATE"
)


VIEW_LINK_CUSTOMER_ACCOUNT_3 = (
    "INSERT INTO metalift.project_customer_links\n"
    "               (project_id, customer_id, customer_account_id, "
    "linked_by, verified_at)\n"
    "               VALUES (:project_id, :customer_id, :account_id, "
    ":actor_id, :verified_at)\n"
    "               ON CONFLICT (project_id) DO NOTHING\n"
    '               RETURNING id AS "linkId", project_id AS "projectId",\n'
    '                         customer_account_id AS "customerAccountId",\n'
    '                         linked_at AS "linkedAt"'
)


VIEW_LINK_CUSTOMER_ACCOUNT_4 = (
    "UPDATE metalift.customers\n"
    "               SET customer_account_id = :account_id, updated_at = "
    "clock_timestamp()\n"
    "               WHERE id = :customer_id AND customer_account_id IS NULL"
)
