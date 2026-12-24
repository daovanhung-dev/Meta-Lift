"""Truy vấn quan hệ hợp đồng và lịch sử trạng thái."""

SQL_DETAIL = """
SELECT c.id AS "contractId", c.id::text AS "contractCode", c.request_id AS "contractRequestId",
       c.lead_id AS "leadId", c.sale_id AS "saleId", c.customer_id AS "customerId",
       c.project_id AS "projectId", c.status, c.created_at AS "createdAt",
       jsonb_build_object('customerId', cu.id,
          'fullName', coalesce(cu.full_name, cr.customer_name),
          'phone', coalesce(cu.phone, l.phone),
          'age', coalesce(cu.age, cr.customer_age),
          'address', coalesce(cu.address, cr.customer_address),
          'nationalIdMasked', CASE WHEN cu.national_id IS NOT NULL
             THEN '********' || right(cu.national_id, 4)
             ELSE '********' || right(cr.national_id, 4) END,
          'serviceName', coalesce(cu.service_name, cr.service_name),
          'accountId', cu.customer_account_id) AS customer,
       jsonb_build_object('saleId', sale.id, 'displayName', sale.display_name) AS sale,
       jsonb_build_object('requestId', cr.id, 'status', cr.status,
                          'submittedAt', cr.submitted_at) AS "creationRequest",
       CASE WHEN sr.id IS NULL THEN NULL ELSE
           jsonb_build_object('signingRecordId', sr.id, 'status', sr.status,
               'plannedDate', sr.planned_date, 'signedAt', sr.signed_at,
               'confirmedAt', sr.confirmed_at, 'confirmedBy', sr.confirmed_by)
       END AS "signingConfirmation",
       COALESCE((SELECT jsonb_agg(jsonb_build_object(
           'evidenceId', e.id, 'mediaRef', e.media_ref, 'contentType', e.content_type,
           'sizeBytes', e.size_bytes, 'capturedAt', e.captured_at, 'uploadedAt', e.uploaded_at)
           ORDER BY e.uploaded_at DESC, e.id DESC)
           FROM metalift.contract_signing_evidence e
           WHERE e.signing_record_id = sr.id), '[]'::jsonb)
           AS "evidenceRefs",
       COALESCE((SELECT jsonb_agg(jsonb_build_object(
           'previousStatus', h.previous_status, 'newStatus', h.new_status,
           'actorId', h.actor_id, 'occurredAt', h.occurred_at, 'reason', h.reason)
           ORDER BY h.occurred_at DESC, h.id DESC)
           FROM metalift.contract_status_history h WHERE h.contract_id = c.id), '[]'::jsonb)
           AS "statusHistory"
FROM metalift.contracts c
LEFT JOIN metalift.customers cu ON cu.id = c.customer_id
JOIN metalift.user_accounts sale ON sale.id = c.sale_id
JOIN metalift.contract_creation_requests cr ON cr.id = c.request_id
JOIN metalift.leads l ON l.id = c.lead_id
LEFT JOIN metalift.contract_signing_records sr ON sr.contract_id = c.id
WHERE c.id = :contract_id
"""
SQL_AUDIT_READ = """
INSERT INTO metalift.audit_events
    (actor_id, actor_role, action, entity_type, entity_id, reason)
VALUES (:actor_id, 'ADMIN', 'CONTRACT_DETAIL_READ', 'CONTRACT', :contract_id,
        'Admin accessed contract and signing evidence metadata')
"""
