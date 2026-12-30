"""Các câu truy vấn hồ sơ lead, insight và đánh giá chăm sóc."""

SQL_LEAD = """
SELECT l.id AS "leadId", l.sale_id AS "saleId",
       jsonb_build_object('fullName', l.full_name, 'phone', l.phone, 'age', l.age,
         'address', l.address, 'objective', l.objective) AS customer,
       jsonb_build_object('saleId', l.sale_id, 'displayName', sale.display_name)
         AS "assignedSale",
       l.initial_potential AS "selfAssessment", l.care_status AS "careStatus",
       l.created_at AS "createdAt",
       l.updated_at AS "updatedAt",
       CASE WHEN ci.id IS NULL THEN NULL ELSE jsonb_build_object(
         'potential', ci.potential, 'sentiment', ci.sentiment,
         'recommendedApproach', ci.approach_advice, 'analyzedAt', ci.analyzed_at,
         'source', 'CUSTOMER_INSIGHT') END AS "potentialAssessment",
       CASE WHEN ce.id IS NULL THEN NULL ELSE jsonb_build_object(
         'evaluationId', ce.id, 'score', ce.score, 'maxScore', ce.max_score,
         'passed', ce.passed, 'evaluatedAt', ce.evaluated_at) END AS "latestCareEvaluation"
FROM metalift.leads l
JOIN metalift.user_accounts sale ON sale.id = l.sale_id
LEFT JOIN LATERAL (
    SELECT id, potential, sentiment, approach_advice, analyzed_at
    FROM metalift.customer_insights WHERE lead_id = l.id
    ORDER BY analyzed_at DESC, id DESC LIMIT 1
) ci ON TRUE
LEFT JOIN LATERAL (
    SELECT id, score, max_score, passed, evaluated_at
    FROM metalift.care_evaluations WHERE lead_id = l.id
    ORDER BY evaluated_at DESC, id DESC LIMIT 1
) ce ON TRUE
WHERE l.id = :lead_id
"""

SQL_CONTRACT_REQUESTS = """
SELECT id AS "requestId", status, submitted_at AS "submittedAt"
FROM metalift.contract_creation_requests
WHERE lead_id = :lead_id
ORDER BY submitted_at DESC, id DESC LIMIT 50
"""

SQL_AUDIT_READ = """
INSERT INTO metalift.audit_events
    (actor_id, actor_role, action, entity_type, entity_id, reason)
VALUES (:actor_id, 'ADMIN', 'LEAD_DETAIL_READ', 'LEAD', :entity_id,
        'Admin accessed lead personal data')
"""

SQL_CARE_SUMMARY = """
SELECT count(*) AS "evaluationCount", avg(score) AS "averageScore",
       max(evaluated_at) AS "lastEvaluatedAt"
FROM metalift.care_evaluations WHERE lead_id = :lead_id
"""

SQL_ACTIVITY_SUMMARY = """
SELECT (SELECT count(*) FROM metalift.lead_communications c WHERE c.lead_id = :lead_id)
          AS "communicationCount",
       (SELECT max(c.occurred_at) FROM metalift.lead_communications c WHERE c.lead_id = :lead_id)
          AS "lastContactAt",
       (SELECT jsonb_build_object('followUpId', f.id, 'scheduledAt', f.scheduled_at,
          'status', f.status, 'purpose', f.purpose)
        FROM metalift.lead_follow_ups f WHERE f.lead_id = :lead_id
        ORDER BY CASE WHEN f.status = 'SCHEDULED' AND f.scheduled_at >= clock_timestamp() THEN 0
                      WHEN f.status = 'SCHEDULED' THEN 1 ELSE 2 END,
                 f.scheduled_at, f.id LIMIT 1) AS "nextFollowUp"
"""
