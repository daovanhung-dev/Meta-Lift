"""Các câu SQL phục vụ API."""

VIEW_SCHEDULE_CONTRACT_SIGNING_1 = (
    "SELECT id, lead_id, sale_id, quotation_id,status,\n"
    "                      customer_name,customer_address,service_name\n"
    "               FROM metalift.contract_creation_requests\n"
    "               WHERE id = :request_id AND sale_id = :sale_id FOR "
    "UPDATE"
)


VIEW_SCHEDULE_CONTRACT_SIGNING_2 = (
    "INSERT INTO metalift.contracts\n"
    "               (request_id,lead_id,sale_id,commercial_quote_id,status)"
    "\n"
    "               VALUES "
    "(:request_id,:lead_id,:sale_id,:quotation,'PENDING_SIGNATURE')\n"
    "               ON CONFLICT (request_id) DO NOTHING\n"
    "               RETURNING id"
)


VIEW_SCHEDULE_CONTRACT_SIGNING_3 = (
    "INSERT INTO metalift.contract_signing_records (contract_id, "
    "planned_date)\n"
    "               VALUES (:contract_id, :planned_date)\n"
    '               RETURNING id AS "recordId", planned_date AS '
    '"plannedDate", status'
)


VIEW_SCHEDULE_CONTRACT_SIGNING_4 = (
    "INSERT INTO metalift.contract_status_history\n"
    "               (contract_id, previous_status, new_status, actor_id, "
    "reason)\n"
    "               VALUES (:contract_id, NULL, 'PENDING_SIGNATURE', "
    ":actor_id,\n"
    "                       'Sale scheduled signing')"
)
