"""Các câu SQL của API hồ sơ thương mại."""

SELECT_LIFT_PROPOSALS_01 = """SELECT id,lead_id,sale_id,version,payload FROM metalift.lift_proposals
           WHERE id=:id AND sale_id=:sale FOR UPDATE"""

SELECT_COMMERCIAL_PRICE_BOOKS_02 = """
SELECT id,vat_rate_basis_points FROM metalift.commercial_price_books
           WHERE status='ACTIVE' AND valid_from<=:today
             AND (valid_until IS NULL OR valid_until>=:today)
           ORDER BY version DESC LIMIT 1 FOR SHARE"""

SELECT_COMMERCIAL_PRICE_ITEMS_03 = """
SELECT id,code,label,unit,unit_price,elevator_type,capacity_from_kg,
                  capacity_to_kg,base_stops,stop_unit_price,is_required
           FROM metalift.commercial_price_items WHERE price_book_id=:book"""

SELECT_COMMERCIAL_QUOTATIONS_04 = """SELECT COALESCE(max(version),0)+1 AS version
           FROM metalift.commercial_quotations WHERE lead_id=:lead"""

INSERT_COMMERCIAL_QUOTATIONS_05 = """INSERT INTO metalift.commercial_quotations
           (lead_id,sale_id,proposal_id,price_book_id,version,line_items,subtotal,
            discount_amount,discount_reason,vat_rate_basis_points,vat_amount,total_amount,valid_until)
           VALUES (:lead,:sale,:proposal,:book,:version,CAST(:lines AS jsonb),:subtotal,
                   :discount,:reason,:vat_rate,:vat,:total,:valid)
           RETURNING id,version,status,subtotal,discount_amount AS "discountAmount",
                     vat_rate_basis_points AS "vatRateBasisPoints",vat_amount AS "vatAmount",
                     total_amount AS "totalAmount",valid_until AS "validUntil",
                     created_at AS "createdAt" """
