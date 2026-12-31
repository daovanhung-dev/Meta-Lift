"""Các câu SQL của API hồ sơ thương mại."""

SELECT_COMMERCIAL_PRICE_BOOKS_01 = """
SELECT id,valid_from,valid_until,status FROM metalift.commercial_price_books
           WHERE id=:id FOR UPDATE"""

SELECT_COMMERCIAL_PRICE_ITEMS_02 = (
    """SELECT id FROM metalift.commercial_price_items WHERE price_book_id=:id LIMIT 1"""
)

UPDATE_COMMERCIAL_PRICE_BOOKS_03 = """UPDATE metalift.commercial_price_books
    SET status='INACTIVE',updated_at=clock_timestamp()
           WHERE status='ACTIVE' AND id<>:id"""

UPDATE_COMMERCIAL_PRICE_BOOKS_04 = """UPDATE metalift.commercial_price_books
           SET status='ACTIVE',approved_by=:actor,updated_at=clock_timestamp()
           WHERE id=:id RETURNING id"""
