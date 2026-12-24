"""Truy vấn dữ liệu phiên Kỹ thuật."""

SQL_SESSION = """
SELECT ua.id AS "userId", ua.display_name AS "displayName", ua.role,
       (SELECT count(*) FROM metalift.technical_assignments ta
        WHERE ta.technician_id = ua.id AND ta.status = 'ACTIVE') AS "activeAssignmentCount"
FROM metalift.user_accounts ua
WHERE ua.id = :technician_id AND ua.role = 'TECHNICIAN' AND ua.is_active
"""
