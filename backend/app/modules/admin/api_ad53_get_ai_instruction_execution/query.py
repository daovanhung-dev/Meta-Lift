"""Các câu truy vấn instruction và trạng thái outbox."""

SQL_EXECUTION = """
SELECT i.id AS "instructionId", i.request_id AS "requestId",
       r.finding_id AS "findingId", i.issued_by AS "issuedBy", i.issued_at AS "issuedAt",
       o.status AS "outboxStatus", o.created_at AS "outboxCreatedAt",
       o.acknowledged_at AS "acknowledgedAt",
       coalesce(e.status, CASE WHEN o.id IS NULL THEN 'NOT_STARTED' ELSE 'PENDING' END)
           AS "executionStatus",
       coalesce(e.status, 'NOT_STARTED') AS "workerExecutionStatus",
       e.id AS "executionId", coalesce(e.attempt_count, 0) AS "attemptCount",
       e.started_at AS "startedAt", e.finished_at AS "finishedAt",
       e.result_summary AS "resultSummary", e.failure_code AS "failureCode",
       coalesce(e.affected_resource_refs, '[]'::jsonb) AS "affectedResourceRefs",
       coalesce((SELECT jsonb_agg(jsonb_build_object(
           'auditEventId', a.id, 'action', a.action, 'occurredAt', a.occurred_at)
           ORDER BY a.occurred_at, a.id)
           FROM metalift.audit_events a
           WHERE a.entity_type = 'ADMIN_INSTRUCTION' AND a.entity_id = i.id), '[]'::jsonb)
           AS "auditRefs"
FROM metalift.admin_instructions i
JOIN metalift.ai_instruction_requests r ON r.id = i.request_id
LEFT JOIN metalift.ai_instruction_outbox o ON o.instruction_id = i.id
LEFT JOIN metalift.ai_instruction_executions e ON e.instruction_id = i.id
WHERE i.id = :instruction_id
"""
