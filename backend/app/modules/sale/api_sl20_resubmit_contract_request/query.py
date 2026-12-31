"""Các câu SQL phục vụ API."""

VIEW_RESUBMIT_CONTRACT_REQUEST_1 = (
    "SELECT id, status FROM metalift.contract_creation_requests\n"
    "               WHERE id = :request_id AND sale_id = :sale_id FOR "
    "UPDATE"
)


VIEW_RESUBMIT_CONTRACT_REQUEST_2 = (
    "UPDATE metalift.contract_creation_requests\n"
    "               SET customer_name = :customer_name, customer_age = "
    ":customer_age,\n"
    "                   national_id = :national_id, customer_address = "
    ":customer_address,\n"
    "                   service_name = :service_name, status = 'PENDING', "
    "decision = NULL,\n"
    "                   reason = NULL, decided_by = NULL, decided_at = "
    "NULL\n"
    "               WHERE id = :request_id\n"
    '               RETURNING id AS "requestId", lead_id AS "leadId",\n'
    '                         customer_name AS "customerName",\n'
    "                         '********' || right(national_id, 4) AS "
    '"nationalIdMasked",\n'
    '                         service_name AS "serviceName", status,\n'
    '                         submitted_at AS "submittedAt", updated_at AS '
    '"updatedAt"'
)
