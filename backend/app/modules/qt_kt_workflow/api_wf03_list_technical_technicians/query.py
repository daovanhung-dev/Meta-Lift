"""Các câu SQL của API quy trình kỹ thuật."""

SELECT_USER_ACCOUNTS_01 = """SELECT id AS "technicianId",display_name AS "displayName"
           FROM metalift.user_accounts WHERE role='TECHNICIAN' AND is_active
           ORDER BY display_name,id"""
