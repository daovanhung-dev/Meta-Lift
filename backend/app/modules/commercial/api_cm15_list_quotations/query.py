"""Các câu SQL của API hồ sơ thương mại."""

SELECT_COMMERCIAL_QUOTATIONS_01 = """SELECT q.id,q.lead_id AS "leadId",q.sale_id AS "saleId",
                      l.full_name AS "customerName",
                      q.version,q.status,q.subtotal,q.discount_amount AS "discountAmount",
                      q.vat_amount AS "vatAmount",q.total_amount AS "totalAmount",
                      q.valid_until AS "validUntil",q.submitted_at AS "submittedAt"
               FROM metalift.commercial_quotations q JOIN metalift.leads l ON l.id=q.lead_id
               WHERE (CAST(:status AS text) IS NULL OR q.status=CAST(:status AS text))
               ORDER BY q.submitted_at DESC NULLS LAST,q.created_at DESC"""

SELECT_COMMERCIAL_QUOTATIONS_02 = """
SELECT q.id,q.lead_id AS "leadId",l.full_name AS "customerName",q.version,q.status,
                      q.subtotal,q.discount_amount AS "discountAmount",q.vat_amount AS "vatAmount",
                      q.total_amount AS "totalAmount",q.valid_until AS "validUntil",
                      q.submitted_at AS "submittedAt"
               FROM metalift.commercial_quotations q JOIN metalift.leads l ON l.id=q.lead_id
               WHERE q.sale_id=:sale
                 AND (CAST(:status AS text) IS NULL OR q.status=CAST(:status AS text))
               ORDER BY q.created_at DESC"""
