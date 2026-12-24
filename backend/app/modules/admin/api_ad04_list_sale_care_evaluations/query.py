"""Các câu SQL phục vụ API này."""

SQL_001 = """SELECT id FROM metalift.user_accounts WHERE id = :sale_id AND role = 'SALE'"""

SQL_002 = """
        SELECT id AS "evaluationId", sale_id AS "saleId", lead_id AS "leadId",
            score AS "score", max_score AS "maxScore", passed AS "passed",
            evaluated_at AS "evaluatedAt", criteria AS "criteria"
        FROM metalift.care_evaluations WHERE {_arg0}
        ORDER BY evaluated_at DESC, id LIMIT :limit OFFSET :offset
    """

SQL_003 = """SELECT count(*) AS total FROM metalift.care_evaluations WHERE {_arg0}"""
