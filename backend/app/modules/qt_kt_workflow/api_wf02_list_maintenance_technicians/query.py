"""Các câu SQL của API quy trình kỹ thuật."""

SELECT_USER_ACCOUNTS_01 = """SELECT a.id AS "technicianId",a.display_name AS "displayName"
           FROM metalift.user_accounts a
           JOIN metalift.staff_responsibilities sr ON sr.user_id=a.id
             AND sr.responsibility='MAINTENANCE' AND sr.revoked_at IS NULL
           WHERE a.role='TECHNICIAN' AND a.is_active
           ORDER BY a.display_name,a.id"""
