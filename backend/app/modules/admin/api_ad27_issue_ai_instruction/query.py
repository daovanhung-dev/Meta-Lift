"""Các câu SQL phục vụ API này."""

SQL_001 = """SELECT id, status FROM metalift.ai_instruction_requests WHERE id = :id FOR UPDATE"""

SQL_002 = """
            INSERT INTO metalift.admin_instructions (request_id, content, issued_by)
            VALUES (:request_id, :content, :issued_by)
            RETURNING id AS "instructionId", request_id AS "requestId",
                content, issued_by AS "issuedBy", issued_at AS "issuedAt"
            """

SQL_003 = """UPDATE metalift.ai_instruction_requests SET status = 'ANSWERED' WHERE id = :id"""

SQL_004 = """INSERT INTO metalift.ai_instruction_outbox (instruction_id) VALUES (:id)"""

SQL_005 = """
INSERT INTO metalift.ai_instruction_executions (instruction_id)
VALUES (:id)
ON CONFLICT (instruction_id) DO NOTHING
"""
