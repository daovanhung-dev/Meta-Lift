"""Các câu SQL phục vụ API."""

VIEW_CREATE_CONTRACT_REQUEST_1 = (
    "SELECT id FROM metalift.leads WHERE id = :lead_id AND sale_id = :sale_id FOR UPDATE"
)


VIEW_CREATE_CONTRACT_REQUEST_2 = (
    "SELECT id FROM metalift.commercial_quotations\n"
    "                   WHERE id=:id AND lead_id=:lead AND sale_id=:sale\n"
    "                     AND status='ACCEPTED' AND "
    "valid_until>=CURRENT_DATE\n"
    "                   FOR UPDATE"
)


VIEW_CREATE_CONTRACT_REQUEST_3 = (
    "SELECT id FROM metalift.contract_creation_requests\n"
    "               WHERE lead_id = :lead_id AND status IN ('PENDING', "
    "'APPROVED') LIMIT 1"
)


VIEW_CREATE_CONTRACT_REQUEST_4 = (
    "INSERT INTO metalift.contract_creation_requests\n"
    "               (lead_id, sale_id, quotation_id, customer_name, "
    "customer_age, national_id,\n"
    "                customer_address, service_name)\n"
    "               VALUES (:lead_id, :sale_id, :quotation_id, "
    ":customer_name,\n"
    "                       :customer_age, :national_id,\n"
    "                       :customer_address, :service_name)\n"
    '               RETURNING id AS "requestId", lead_id AS "leadId",\n'
    '                         customer_name AS "customerName",\n'
    "                         '********' || right(national_id, 4) AS "
    '"nationalIdMasked",\n'
    '                         service_name AS "serviceName", status,\n'
    '                         submitted_at AS "submittedAt", updated_at AS '
    '"updatedAt"'
)
