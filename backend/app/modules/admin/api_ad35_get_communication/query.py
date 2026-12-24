"""Truy vấn nội dung giao tiếp, đánh giá và insight đã lưu."""

SQL_DETAIL = """
SELECT c.id AS "communicationId", c.lead_id AS "leadId", c.sale_id AS "saleId",
       sale.display_name AS "saleDisplayName", c.kind, c.channel, c.direction,
       c.occurred_at AS "occurredAt", c.duration_seconds AS "durationSeconds",
       c.content_text AS "messageContent", c.transcript_text AS transcript,
       jsonb_build_object('available', c.recording_status = 'AVAILABLE',
           'mediaRef', CASE WHEN c.recording_status = 'AVAILABLE'
               THEN c.recording_ref ELSE NULL END,
           'status', c.recording_status) AS recording,
       c.analysis_status AS "analysisStatus",
       (SELECT to_jsonb(e) - 'communication_id' FROM (
           SELECT ce.id AS "evaluationId", ce.score, ce.max_score AS "maxScore",
                  ce.passed, ce.criteria, ce.evaluated_at AS "evaluatedAt"
           FROM metalift.care_evaluations ce WHERE ce.communication_id = c.id
           ORDER BY ce.evaluated_at DESC, ce.id DESC LIMIT 1
       ) e) AS "careEvaluation",
       (SELECT to_jsonb(i) FROM (
           SELECT ci.potential, ci.sentiment, ci.approach_advice AS "approachAdvice",
                  ci.analyzed_at AS "analyzedAt"
           FROM metalift.customer_insights ci WHERE ci.communication_id = c.id
           ORDER BY ci.analyzed_at DESC, ci.id DESC LIMIT 1
       ) i) AS "customerAnalysis"
FROM metalift.lead_communications c
JOIN metalift.user_accounts sale ON sale.id = c.sale_id
WHERE c.id = :communication_id
"""

SQL_AUDIT_READ = """
INSERT INTO metalift.audit_events
    (actor_id, actor_role, action, entity_type, entity_id, reason)
VALUES (:actor_id, 'ADMIN', 'LEAD_COMMUNICATION_DETAIL_READ',
        'LEAD_COMMUNICATION', :communication_id,
        'Admin accessed lead communication details')
"""
