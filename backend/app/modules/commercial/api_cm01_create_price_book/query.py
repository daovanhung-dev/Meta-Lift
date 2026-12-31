"""Các câu SQL của API hồ sơ thương mại."""

SELECT_DATA_01 = (
    """SELECT pg_advisory_xact_lock(hashtext('commercial_price_book:' || CAST(:name AS text)))"""
)

SELECT_COMMERCIAL_PRICE_BOOKS_02 = """SELECT COALESCE(max(version),0)+1 AS version
           FROM metalift.commercial_price_books WHERE name=:name"""

INSERT_COMMERCIAL_PRICE_BOOKS_03 = """INSERT INTO metalift.commercial_price_books
           (name,version,vat_rate_basis_points,valid_from,valid_until,created_by)
           VALUES (:name,:version,:vat,:start,:end,:actor)
           RETURNING id"""

INSERT_COMMERCIAL_PRICE_ITEMS_04 = """INSERT INTO metalift.commercial_price_items
               (price_book_id,code,label,unit,unit_price,elevator_type,
                capacity_from_kg,capacity_to_kg,base_stops,stop_unit_price,is_required,sort_order)
               VALUES (:book,:code,:label,:unit,:price,:type,:cap_from,:cap_to,
                       :stops,:stop_price,:required,:sort)"""
