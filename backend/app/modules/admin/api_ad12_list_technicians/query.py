"""Các câu SQL phục vụ API này."""

SQL_001 = """SELECT id AS "technicianId", display_name AS "displayName"
            FROM metalift.user_accounts WHERE {_arg0}
            ORDER BY display_name, id LIMIT :limit OFFSET :offset"""

SQL_002 = """SELECT count(*) AS total FROM metalift.user_accounts WHERE {_arg0}"""
