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
