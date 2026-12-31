"""Các câu SQL của API Sale."""

SQL_01 = """SELECT id FROM metalift.leads WHERE id = :lead_id AND sale_id = :sale_id"""

SQL_02 = """FROM metalift.customer_insights ci WHERE ci.lead_id = :lead_id
      AND (CAST(:conversation_id AS UUID) IS NULL OR ci.communication_id = :conversation_id)
      AND (CAST(:from_at AS TIMESTAMPTZ) IS NULL OR ci.analyzed_at >= :from_at)
      AND (CAST(:to_at AS TIMESTAMPTZ) IS NULL OR ci.analyzed_at <= :to_at)
      AND EXISTS (SELECT 1 FROM metalift.leads l
                  WHERE l.id = ci.lead_id AND l.sale_id = :sale_id)"""

SQL_03 = """SELECT ci.id AS "insightId", ci.lead_id AS "leadId",
          ci.communication_id AS "conversationId", ci.potential, ci.sentiment,
          ci.approach_advice AS "approachAdvice", ci.analyzed_at AS "analyzedAt",
          ci.evidence_refs AS "evidenceRefs" """

SQL_04 = """ ORDER BY ci.analyzed_at DESC, ci.id DESC LIMIT :limit OFFSET :offset"""

SQL_05 = """SELECT count(*) AS total """
