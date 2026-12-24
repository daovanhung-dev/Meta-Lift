"""Các câu SQL phục vụ API này."""

SQL_001 = """
        SELECT id AS "findingId", summary, detected_at AS "detectedAt",
            subject_type AS "subjectType", subject_id AS "subjectId",
            requires_instruction AS "requiresInstruction",
            NULL::text AS severity,
            NULL::text AS "findingType",
            NULL::jsonb AS "evidenceRefs",
            NULL::jsonb AS "observedFacts",
            NULL::jsonb AS inference,
            NULL::jsonb AS "recommendedActions",
            NULL::jsonb AS "analysisMetadata",
            (SELECT coalesce(jsonb_agg(jsonb_build_object(
                'requestId', r.id, 'status', r.status, 'requestedAt', r.requested_at)
                ORDER BY r.requested_at DESC, r.id DESC), '[]'::jsonb)
             FROM metalift.ai_instruction_requests r WHERE r.finding_id = f.id)
                AS "instructionRequestRefs",
            (SELECT coalesce(jsonb_agg(jsonb_build_object('instructionId', i.id,
                'outboxStatus', o.status, 'createdAt', o.created_at,
                'acknowledgedAt', o.acknowledged_at) ORDER BY o.created_at DESC), '[]'::jsonb)
             FROM metalift.ai_instruction_requests r
             JOIN metalift.admin_instructions i ON i.request_id = r.id
             LEFT JOIN metalift.ai_instruction_outbox o ON o.instruction_id = i.id
             WHERE r.finding_id = f.id) AS "instructionOutboxSummary",
            NULL::jsonb AS "executionSummary"
        FROM metalift.ai_review_findings f WHERE f.id = :id
        """
