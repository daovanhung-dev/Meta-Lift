"""Các câu SQL của API quy trình kỹ thuật."""

SELECT_STAFF_RESPONSIBILITIES_01 = """
SELECT responsibility,granted_at AS "grantedAt",granted_by AS "grantedBy"
           FROM metalift.staff_responsibilities
           WHERE user_id=:user AND revoked_at IS NULL ORDER BY responsibility"""
