"""Các câu SQL của API hồ sơ thương mại."""

SELECT_COMMERCIAL_PRICE_BOOKS_01 = """SELECT id FROM metalift.commercial_price_books
           WHERE status='ACTIVE' AND valid_from<=:today
             AND (valid_until IS NULL OR valid_until>=:today)
           ORDER BY version DESC LIMIT 1"""
