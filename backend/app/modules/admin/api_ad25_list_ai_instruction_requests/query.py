"""Các câu SQL phục vụ API này."""

SQL_001 = """FROM metalift.ai_instruction_requests r
        JOIN metalift.ai_review_findings f ON f.id = r.finding_id
        LEFT JOIN metalift.admin_instructions i ON i.request_id = r.id WHERE {_arg0}"""

SQL_002 = """
        SELECT r.id AS "requestId",
            jsonb_build_object('findingId', f.id, 'summary', f.summary,
                'detectedAt', f.detected_at, 'subjectType', f.subject_type,
                'subjectId', f.subject_id,
                'requiresInstruction', f.requires_instruction) AS finding,
            r.question, r.requested_at AS "requestedAt", r.status,
            CASE WHEN i.id IS NULL THEN NULL ELSE jsonb_build_object(
                'instructionId', i.id, 'requestId', i.request_id,
                'content', i.content, 'issuedBy', i.issued_by, 'issuedAt', i.issued_at)
            END AS instruction
        {_arg0}
        ORDER BY r.requested_at DESC, r.id LIMIT :limit OFFSET :offset
    """

SQL_003 = """SELECT count(*) AS total {_arg0}"""
