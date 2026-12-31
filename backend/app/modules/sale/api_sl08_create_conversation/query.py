"""Các câu SQL phục vụ API."""

VIEW_CREATE_CONVERSATION_1 = (
    "SELECT id FROM metalift.leads WHERE id = :lead_id AND sale_id = :sale_id FOR UPDATE"
)


VIEW_CREATE_CONVERSATION_2 = (
    "SELECT media_ref FROM metalift.media_assets\n"
    "                   WHERE media_ref = :media_ref AND owner_user_id = "
    ":sale_id\n"
    "                     AND parent_type = 'LEAD' AND parent_id = "
    ":lead_id\n"
    "                     AND content_type LIKE 'audio/%'"
)


VIEW_CREATE_CONVERSATION_3 = (
    "INSERT INTO metalift.lead_communications\n"
    "               (lead_id, sale_id, sender_user_id, kind, channel, "
    "direction, occurred_at,\n"
    "                content_text, recording_ref, recording_status, "
    "analysis_status)\n"
    "               VALUES (:lead_id, :sale_id, :sale_id, :kind, :channel, "
    "'OUTBOUND',\n"
    "                       :occurred_at, :content_text, :audio_ref,\n"
    "                       :recording_status,\n"
    "                       'QUEUED')\n"
    '               RETURNING id AS "conversationId", lead_id AS "leadId", '
    'sale_id AS "saleId",\n'
    '                         kind, channel, occurred_at AS "occurredAt",\n'
    '                         left(content_text, 240) AS "contentPreview",\n'
    '                         content_ref AS "contentRef", recording_ref '
    'AS "audioRef",\n'
    '                         analysis_status AS "analysisStatus", '
    'created_at AS "createdAt"'
)


VIEW_CREATE_CONVERSATION_4 = (
    "INSERT INTO metalift.media_assets\n"
    "                   (media_ref, parent_type, parent_id, owner_user_id, "
    "content_type,\n"
    "                    size_bytes, sha256, storage_key, inline_content, "
    "created_by)\n"
    "                   VALUES (:media_ref, 'LEAD_COMMUNICATION', "
    ":parent_id, :owner_id,\n"
    "                           'text/plain; charset=utf-8', :size_bytes, "
    ":sha256, NULL,\n"
    "                           :inline_content, :owner_id)"
)


VIEW_CREATE_CONVERSATION_5 = (
    "UPDATE metalift.lead_communications SET content_ref = :content_ref WHERE id = :id"
)


VIEW_CREATE_CONVERSATION_6 = (
    "INSERT INTO metalift.sale_analysis_operations (communication_id)\n"
    "               VALUES (:communication_id)\n"
    '               RETURNING id AS "operationId", created_at AS '
    '"createdAt"'
)


VIEW_CREATE_CONVERSATION_7 = (
    "INSERT INTO metalift.sale_analysis_outbox (operation_id, payload)\n"
    "               VALUES (:operation_id, CAST(:payload AS JSONB))"
)
