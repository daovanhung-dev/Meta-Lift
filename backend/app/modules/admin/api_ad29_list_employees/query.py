"""Các câu truy vấn danh sách nhân viên."""

SQL_FROM = """
FROM metalift.user_accounts a
WHERE a.role IN ('SALE', 'TECHNICIAN')
  AND (CAST(:q AS TEXT) IS NULL OR a.display_name ILIKE :q
       OR a.username ILIKE :q OR a.phone ILIKE :q)
  AND (CAST(:role AS TEXT) IS NULL OR a.role = :role)
  AND (CAST(:is_active AS BOOLEAN) IS NULL OR a.is_active = :is_active)
"""

SQL_ROWS = (
    """
SELECT a.id AS "employeeId", a.display_name AS "displayName", a.role,
       a.username,
       CASE WHEN a.phone IS NULL THEN NULL
            ELSE left(a.phone, 3) || '****' || right(a.phone, 2) END AS "phoneMasked",
       a.is_active AS "isActive", a.created_at AS "createdAt",
       a.updated_at AS "updatedAt", a.last_login_at AS "lastActivityAt"
"""
    + SQL_FROM
    + """
ORDER BY a.created_at DESC, a.id DESC LIMIT :limit OFFSET :offset
"""
)

SQL_COUNT = "SELECT count(*) AS total " + SQL_FROM
