"""Các câu SQL phục vụ API."""

VIEW_CREATE_PROJECT_REQUEST_1 = (
    "SELECT p.id, p.customer_id, c.phone, p.owner_address, "
    "p.address_status\n"
    "               FROM metalift.projects p\n"
    "               JOIN metalift.customers c ON c.id = p.customer_id\n"
    "               WHERE p.id = :project_id AND p.sale_id = :sale_id FOR "
    "UPDATE OF p"
)


VIEW_CREATE_PROJECT_REQUEST_2 = (
    "SELECT id FROM metalift.contracts\n"
    "               WHERE project_id = :project_id AND sale_id = :sale_id "
    "AND status = 'SIGNED'\n"
    "               LIMIT 1"
)


VIEW_CREATE_PROJECT_REQUEST_3 = (
    'SELECT pcl.id AS "linkId", pcl.project_id AS "projectId",\n'
    '                      pcl.customer_account_id AS "customerAccountId",\n'
    '                      a.display_name AS "customerDisplayName", '
    'pcl.linked_at AS "linkedAt"\n'
    "               FROM metalift.project_customer_links pcl\n"
    "               JOIN metalift.user_accounts a ON a.id = "
    "pcl.customer_account_id\n"
    "               WHERE pcl.project_id = :project_id LIMIT 1"
)


VIEW_CREATE_PROJECT_REQUEST_4 = (
    "INSERT INTO metalift.project_requests\n"
    "               (project_id, sale_id, owner_details)\n"
    "               VALUES (:project_id, :sale_id, CAST(:owner_details AS "
    "jsonb))\n"
    '               RETURNING id AS "requestId", project_id AS '
    '"projectId", sale_id AS "saleId",\n'
    '                         owner_details AS "ownerDetails", status, '
    'submitted_at AS "submittedAt"'
)


VIEW_CREATE_PROJECT_REQUEST_5 = (
    "INSERT INTO metalift.handover_supports\n"
    "               (project_id, customer_account_id, started_by)\n"
    "               VALUES (:project_id, :customer_account_id, "
    ":started_by)\n"
    "               ON CONFLICT (project_id) DO NOTHING"
)
