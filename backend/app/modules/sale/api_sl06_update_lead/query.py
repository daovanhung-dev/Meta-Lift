"""Các câu SQL phục vụ API."""

VIEW_UPDATE_LEAD_1 = (
    "SELECT id, care_status FROM metalift.leads\n"
    "               WHERE id = :lead_id AND sale_id = :sale_id FOR UPDATE"
)


VIEW_UPDATE_LEAD_2 = (
    "SELECT id FROM metalift.leads\n"
    "                   WHERE sale_id = :sale_id AND phone = :phone AND id "
    "<> :lead_id LIMIT 1"
)


VIEW_UPDATE_LEAD_3 = (
    "UPDATE metalift.leads SET\n"
    "                 phone = coalesce(:phone, phone), full_name = "
    "coalesce(:full_name, full_name),\n"
    "                 age = coalesce(:age, age), address = "
    "coalesce(:address, address),\n"
    "                 objective = coalesce(:objective, objective),\n"
    "                 initial_potential = coalesce(:initial_potential, "
    "initial_potential),\n"
    "                 care_status = coalesce(:care_status, care_status),\n"
    "                 updated_at = clock_timestamp()\n"
    "               WHERE id = :lead_id AND sale_id = :sale_id\n"
    '               RETURNING id AS "leadId", sale_id AS "saleId", phone, '
    'full_name AS "fullName",\n'
    "                         age, address, objective, initial_potential "
    'AS "initialPotential",\n'
    '                         care_status AS "careStatus",\n'
    '                         created_at AS "createdAt", updated_at AS '
    '"updatedAt"'
)


VIEW_UPDATE_LEAD_4 = (
    'SELECT max(occurred_at) AS "lastConversationAt" FROM '
    "metalift.lead_communications WHERE lead_id = :lead_id"
)


VIEW_UPDATE_LEAD_5 = (
    'SELECT id AS "insightId", communication_id AS "conversationId",\n'
    '              potential, sentiment, analyzed_at AS "analyzedAt"\n'
    "              FROM metalift.customer_insights WHERE lead_id = "
    ":lead_id\n"
    "              ORDER BY analyzed_at DESC, id DESC LIMIT 1"
)
