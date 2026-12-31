"""Các câu SQL của API hồ sơ thương mại."""

SELECT_STAFF_RESPONSIBILITIES_01 = """SELECT user_id FROM metalift.staff_responsibilities
           WHERE user_id=:user AND responsibility='ACCOUNTING' AND revoked_at IS NULL"""

SELECT_COMMERCIAL_PAYMENT_REQUESTS_02 = (
    """SELECT id,status FROM metalift.commercial_payment_requests WHERE id=:id FOR UPDATE"""
)
