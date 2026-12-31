"""Các câu SQL của API Sale."""

SQL_01 = """SELECT id FROM metalift.leads WHERE id = :lead_id AND sale_id = :sale_id"""

SQL_02 = """FROM metalift.care_evaluations ce WHERE ce.lead_id = :lead_id
      AND ce.sale_id = :sale_id AND (CAST(:conversation_id AS UUID) IS NULL
        OR ce.communication_id = :conversation_id)
      AND (CAST(:from_at AS TIMESTAMPTZ) IS NULL OR ce.evaluated_at >= :from_at)
      AND (CAST(:to_at AS TIMESTAMPTZ) IS NULL OR ce.evaluated_at <= :to_at)
      AND EXISTS (SELECT 1 FROM metalift.leads l
                  WHERE l.id = ce.lead_id AND l.sale_id = :sale_id)"""

SQL_03 = """SELECT ce.id AS "evaluationId", ce.lead_id AS "leadId",
          ce.communication_id AS "conversationId", ce.sale_id AS "saleId",
          ce.score, ce.max_score AS "maxScore", ce.passed,
          ce.evaluated_at AS "evaluatedAt", ce.criteria """

SQL_04 = """ ORDER BY ce.evaluated_at DESC, ce.id DESC LIMIT :limit OFFSET :offset"""

SQL_05 = """SELECT count(*) AS total """
