"""Các câu SQL của API Sale."""

SQL_01 = """SELECT id AS "userId", display_name AS "displayName"
FROM metalift.user_accounts WHERE id = :user_id AND role = 'SALE' AND is_active"""
