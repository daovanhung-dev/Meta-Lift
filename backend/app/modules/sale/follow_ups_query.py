"""Các câu SQL dùng chung theo nghiệp vụ."""

SQL_LIST_SALE_LEAD_FOLLOW_UPS_1 = (
    "SELECT id FROM metalift.leads WHERE id = :lead_id AND sale_id = :sale_id"
)


SQL_CREATE_SALE_LEAD_FOLLOW_UP_1 = (
    "SELECT id FROM metalift.leads WHERE id = :lead_id AND sale_id = :sale_id FOR UPDATE"
)


SQL_CREATE_SALE_LEAD_FOLLOW_UP_2 = (
    "INSERT INTO metalift.lead_follow_ups\n"
    "               (lead_id, sale_id, scheduled_at, purpose, status)\n"
    "               VALUES (:lead_id, :sale_id, :scheduled_at, :purpose, "
    "'SCHEDULED')\n"
    '               RETURNING id AS "followUpId", lead_id AS "leadId", '
    'sale_id AS "saleId",\n'
    '                         scheduled_at AS "scheduledAt", purpose, '
    "status,\n"
    '                         completed_at AS "completedAt", notified_at '
    'AS "notifiedAt",\n'
    "                         related_communication_id AS "
    '"relatedCommunicationId",\n'
    '                         FALSE AS "isOverdue", created_at AS '
    '"createdAt",\n'
    '                         updated_at AS "updatedAt" '
)


SQL_CREATE_SALE_LEAD_FOLLOW_UP_3 = (
    "INSERT INTO metalift.lead_follow_up_events\n"
    "               (follow_up_id, actor_id, previous_status, new_status, "
    "reason)\n"
    "               VALUES (:follow_up_id, :actor_id, NULL, 'SCHEDULED', "
    ":reason)"
)


SQL_UPDATE_SALE_FOLLOW_UP_1 = (
    "SELECT id, lead_id, sale_id, status\n"
    "               FROM metalift.lead_follow_ups\n"
    "               WHERE id = :follow_up_id AND sale_id = :sale_id FOR "
    "UPDATE"
)


SQL_UPDATE_SALE_FOLLOW_UP_2 = (
    "SELECT id FROM metalift.lead_communications\n"
    "                   WHERE id = :comm_id AND lead_id = :lead_id AND "
    "sale_id = :sale_id"
)


SQL_UPDATE_SALE_FOLLOW_UP_3 = (
    "UPDATE metalift.lead_follow_ups\n"
    "               SET status = :status,\n"
    "                   completed_at = CASE WHEN :status = 'COMPLETED'\n"
    "                       THEN clock_timestamp() ELSE NULL END,\n"
    "                   related_communication_id = COALESCE(:comm_id, "
    "related_communication_id),\n"
    "                   updated_at = clock_timestamp()\n"
    "               WHERE id = :follow_up_id\n"
    '               RETURNING id AS "followUpId", lead_id AS "leadId", '
    'sale_id AS "saleId",\n'
    '                         scheduled_at AS "scheduledAt", purpose, '
    "status,\n"
    '                         completed_at AS "completedAt", notified_at '
    'AS "notifiedAt",\n'
    "                         related_communication_id AS "
    '"relatedCommunicationId",\n'
    '                         FALSE AS "isOverdue", created_at AS '
    '"createdAt",\n'
    '                         updated_at AS "updatedAt" '
)


SQL_UPDATE_SALE_FOLLOW_UP_4 = (
    "INSERT INTO metalift.lead_follow_up_events\n"
    "               (follow_up_id, actor_id, previous_status, new_status, "
    "reason)\n"
    "               VALUES (:follow_up_id, :actor_id, :prev_status, "
    ":new_status, :reason)"
)
