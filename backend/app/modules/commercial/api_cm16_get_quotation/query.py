"""Các câu SQL của API hồ sơ thương mại."""

SELECT_COMMERCIAL_QUOTATIONS_01 = """
SELECT q.id,q.lead_id AS "leadId",q.sale_id AS "saleId",l.full_name AS "customerName",
                  l.phone AS "customerPhone",l.address AS "customerAddress",q.version,q.status,
                  q.line_items AS "lineItems",q.subtotal,q.discount_amount AS "discountAmount",
                  q.discount_reason AS "discountReason",
                  q.vat_rate_basis_points AS "vatRateBasisPoints",
                  q.vat_amount AS "vatAmount",q.total_amount AS "totalAmount",
                  q.valid_until AS "validUntil",q.decision_reason AS "decisionReason",
                  q.created_at AS "createdAt",q.submitted_at AS "submittedAt",
                  q.decided_at AS "decidedAt",
                  q.accepted_at AS "acceptedAt"
           FROM metalift.commercial_quotations q
           JOIN metalift.leads l ON l.id=q.lead_id WHERE q.id=:id"""
