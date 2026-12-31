"""Các câu SQL của API Sale."""

SQL_01 = """SELECT o.id AS "operationId", o.communication_id AS "conversationId",
          o.status, o.created_at AS "createdAt", o.completed_at AS "completedAt",
          o.evaluation_id AS "evaluationId", o.insight_id AS "insightId",
          o.failure_code AS "failureCode"
          FROM metalift.sale_analysis_operations o
          JOIN metalift.lead_communications c ON c.id = o.communication_id
          WHERE o.id = :operation_id AND c.sale_id = :sale_id"""
