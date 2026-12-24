"""Các câu SQL phục vụ API này."""

SQL_001 = """
            SELECT id AS "findingId", summary, detected_at AS "detectedAt",
                subject_type AS "subjectType", subject_id AS "subjectId",
                requires_instruction AS "requiresInstruction"
            FROM metalift.ai_review_findings WHERE {_arg0}
            ORDER BY detected_at DESC, id LIMIT :limit OFFSET :offset
        """

SQL_002 = """SELECT count(*) AS total FROM metalift.ai_review_findings WHERE {_arg0}"""
