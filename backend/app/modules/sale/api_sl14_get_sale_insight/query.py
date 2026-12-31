"""Các câu SQL của API Sale."""

SQL_01 = """SELECT ci.id AS "insightId", ci.lead_id AS "leadId",
          ci.communication_id AS "conversationId", ci.potential, ci.sentiment,
          ci.approach_advice AS "approachAdvice", ci.analyzed_at AS "analyzedAt",
          ci.evidence_refs AS "evidenceRefs"
          FROM metalift.customer_insights ci JOIN metalift.leads l ON l.id = ci.lead_id
          WHERE ci.id = :insight_id AND l.sale_id = :sale_id"""
