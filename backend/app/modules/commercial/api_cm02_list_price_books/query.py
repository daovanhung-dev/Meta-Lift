"""Các câu SQL của API hồ sơ thương mại."""

SELECT_COMMERCIAL_PRICE_BOOKS_01 = """
SELECT id,name,version,vat_rate_basis_points AS "vatRateBasisPoints",
                  valid_from AS "validFrom",valid_until AS "validUntil",status,
                  created_at AS "createdAt"
           FROM metalift.commercial_price_books ORDER BY created_at DESC,id DESC"""
