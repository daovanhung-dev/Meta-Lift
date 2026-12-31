"""Các câu SQL của API Sale."""

SQL_01 = """SELECT ce.id AS "evaluationId", ce.lead_id AS "leadId",
          ce.communication_id AS "conversationId", ce.sale_id AS "saleId",
          ce.score, ce.max_score AS "maxScore", ce.passed,
          ce.evaluated_at AS "evaluatedAt", ce.criteria
          FROM metalift.care_evaluations ce JOIN metalift.leads l ON l.id = ce.lead_id
          WHERE ce.id = :evaluation_id AND l.sale_id = :sale_id"""
