"""Các câu SQL của API hồ sơ thương mại."""

SELECT_COMMERCIAL_PAYMENT_REQUESTS_01 = """
SELECT id,contract_id AS "contractId",site_id AS "siteId",installment,
                  target_percent AS "targetPercent",cumulative_due AS "cumulativeDue",
                  amount,status,sequence_number AS "sequenceNumber",
                  sent_at AS "sentAt",evidence_refs AS "evidenceRefs",created_at AS "createdAt"
           FROM metalift.commercial_payment_requests WHERE contract_id=:contract
           ORDER BY created_at,sequence_number"""
