"""Các câu SQL phục vụ API."""

VIEW_CONFIRM_CONTRACT_SIGNING_1 = (
    "SELECT sr.id AS record_id, sr.status AS signing_status, "
    "sr.contract_id,\n"
    "                      c.status AS contract_status, c.request_id, "
    "c.lead_id, c.sale_id,\n"
    "                      cr.customer_name, cr.customer_age, "
    "cr.national_id,\n"
    "                      cr.customer_address, cr.service_name, "
    "cr.quotation_id,\n"
    "                      q.total_amount AS quotation_total_amount, "
    "l.phone\n"
    "               FROM metalift.contract_signing_records sr\n"
    "               JOIN metalift.contracts c ON c.id = sr.contract_id\n"
    "               JOIN metalift.contract_creation_requests cr ON cr.id = "
    "c.request_id\n"
    "               LEFT JOIN metalift.commercial_quotations q ON q.id = "
    "cr.quotation_id\n"
    "               JOIN metalift.leads l ON l.id = c.lead_id\n"
    "               WHERE sr.id = :record_id AND c.sale_id = :sale_id\n"
    "               FOR UPDATE OF sr, c"
)


VIEW_CONFIRM_CONTRACT_SIGNING_2 = (
    "SELECT id FROM metalift.contract_signing_evidence\n"
    "               WHERE signing_record_id = :record_id AND id = "
    "ANY(CAST(:photo_ids AS UUID[]))"
)


VIEW_CONFIRM_CONTRACT_SIGNING_3 = (
    "INSERT INTO metalift.customers\n"
    "               (source_lead_id, full_name, phone, age, address, "
    "national_id, service_name)\n"
    "               VALUES (:lead_id, :full_name, :phone, :age, :address, "
    ":national_id, :service_name)\n"
    "               ON CONFLICT (source_lead_id) DO NOTHING\n"
    '               RETURNING id AS "customerId"'
)


VIEW_CONFIRM_CONTRACT_SIGNING_4 = (
    'SELECT id AS "customerId"\n'
    "                   FROM metalift.customers WHERE source_lead_id = "
    ":lead_id FOR UPDATE"
)


VIEW_CONFIRM_CONTRACT_SIGNING_5 = (
    "INSERT INTO metalift.projects\n"
    "               (sale_id, customer_id, stage, address_status, "
    "owner_full_name,\n"
    "                owner_phone, owner_address,\n"
    "                owner_age, owner_national_id, owner_service_name)\n"
    "               VALUES (:sale_id, :customer_id, 'HANDOVER', 'PENDING', "
    ":owner_full_name,\n"
    "                       :owner_phone,\n"
    "                       :owner_address, :owner_age, "
    ":owner_national_id, :owner_service_name)\n"
    '               RETURNING id AS "projectId", stage, created_at AS '
    '"createdAt"'
)


VIEW_CONFIRM_CONTRACT_SIGNING_6 = (
    "UPDATE metalift.contract_signing_records\n"
    "               SET status = 'CONFIRMED', signed_at = :signed_at,\n"
    "                   confirmed_at = clock_timestamp(), confirmed_by = "
    ":actor_id,\n"
    "                   updated_at = clock_timestamp() WHERE id = "
    ":record_id"
)


VIEW_CONFIRM_CONTRACT_SIGNING_7 = (
    "UPDATE metalift.contracts\n"
    "               SET status = 'SIGNED', customer_id = :customer_id, "
    "project_id = :project_id,\n"
    "                   commercial_quote_id = :quotation_id,\n"
    "                   total_amount = "
    "COALESCE(:total_amount,total_amount),\n"
    "                   updated_at = clock_timestamp() WHERE id = "
    ":contract_id"
)


VIEW_CONFIRM_CONTRACT_SIGNING_8 = (
    "UPDATE metalift.leads\n"
    "               SET care_status = 'SIGNED', updated_at = "
    "clock_timestamp()\n"
    "               WHERE id = :lead_id"
)


VIEW_CONFIRM_CONTRACT_SIGNING_9 = (
    "INSERT INTO metalift.contract_status_history\n"
    "               (contract_id, previous_status, new_status, actor_id, "
    "reason)\n"
    "               VALUES (:contract_id, 'PENDING_SIGNATURE', 'SIGNED', "
    ":actor_id,\n"
    "                       'Sale confirmed signed contract with stored "
    "evidence')"
)


VIEW_CONFIRM_CONTRACT_SIGNING_10 = (
    'SELECT confirmed_at AS "confirmedAt"\n'
    "               FROM metalift.contract_signing_records WHERE id = "
    ":record_id"
)


VIEW_CONFIRM_CONTRACT_SIGNING_11 = (
    'SELECT id AS "photoId", signing_record_id AS "recordId",\n'
    '               media_ref AS "mediaRef", content_type AS '
    '"contentType",\n'
    '               size_bytes AS "sizeBytes", captured_at AS '
    '"capturedAt",\n'
    '               uploaded_at AS "uploadedAt"\n'
    "               FROM metalift.contract_signing_evidence\n"
    "               WHERE signing_record_id = :record_id ORDER BY "
    "uploaded_at, id"
)
