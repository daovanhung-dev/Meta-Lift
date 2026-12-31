"""Các câu SQL của API hồ sơ thương mại."""

UPDATE_COMMERCIAL_QUOTATIONS_01 = """UPDATE metalift.commercial_quotations SET status='ACCEPTED',
                  accepted_at=clock_timestamp(),accepted_by=:sale
           WHERE id=:id AND sale_id=:sale AND status IN ('APPROVED','SENT') AND valid_until>=:today
           RETURNING id,status,total_amount AS "totalAmount",accepted_at AS "acceptedAt" """
