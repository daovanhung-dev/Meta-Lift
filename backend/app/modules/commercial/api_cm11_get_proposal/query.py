"""Các câu SQL của API hồ sơ thương mại."""

SELECT_LIFT_PROPOSALS_01 = """
SELECT id,lead_id AS "leadId",sale_id AS "saleId",version,status,payload,
                  created_at AS "createdAt",updated_at AS "updatedAt"
           FROM metalift.lift_proposals WHERE id=:id AND sale_id=:sale"""

SELECT_COMMERCIAL_QUOTATIONS_02 = """
SELECT id,version,status,subtotal,discount_amount AS "discountAmount",
                  vat_amount AS "vatAmount",total_amount AS "totalAmount",
                  valid_until AS "validUntil",created_at AS "createdAt"
           FROM metalift.commercial_quotations WHERE proposal_id=:id ORDER BY version DESC"""
