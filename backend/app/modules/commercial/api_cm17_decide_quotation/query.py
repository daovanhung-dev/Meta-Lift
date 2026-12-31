"""Các câu SQL của API hồ sơ thương mại."""

UPDATE_COMMERCIAL_QUOTATIONS_01 = """
UPDATE metalift.commercial_quotations SET status=:status,decision_reason=:reason,
                  decided_by=:actor,decided_at=clock_timestamp()
           WHERE id=:id AND status='PENDING_APPROVAL'
           RETURNING id,lead_id AS "leadId",sale_id AS "saleId",status,
                     total_amount AS "totalAmount",
                     decided_at AS "decidedAt" """
