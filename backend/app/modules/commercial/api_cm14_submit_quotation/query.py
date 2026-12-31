"""Các câu SQL của API hồ sơ thương mại."""

UPDATE_COMMERCIAL_QUOTATIONS_01 = """
UPDATE metalift.commercial_quotations SET status='PENDING_APPROVAL',
                  submitted_at=clock_timestamp()
           WHERE id=:id AND sale_id=:sale AND status IN ('DRAFT','NEEDS_CHANGES')
             AND valid_until>=:today
           RETURNING id,status,version,total_amount AS "totalAmount",
                     submitted_at AS "submittedAt" """
