"""Các câu SQL phục vụ API này."""

SQL_001 = """
SELECT status, sale_id FROM metalift.contract_creation_requests
WHERE id = :id FOR UPDATE
"""

SQL_002 = """
            UPDATE metalift.contract_creation_requests
            SET status = :status, decision = :decision, reason = :reason,
                decided_by = :actor_id, decided_at = clock_timestamp()
            WHERE id = :request_id
            """


VIEW__DECIDE_CONTRACT_COMMAND_1 = (
    "INSERT INTO metalift.sale_notifications\n"
    "               (recipient_sale_id, kind, message, reference_type, "
    "reference_id)\n"
    "               VALUES (:sale_id, 'CONTRACT_REQUEST_DECISION', "
    ":message,\n"
    "                       'CONTRACT_REQUEST', :request_id)\n"
    "               ON CONFLICT DO NOTHING"
)
