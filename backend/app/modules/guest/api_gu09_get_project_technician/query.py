"""Các câu SQL lấy assignment Kỹ thuật ACTIVE."""

SQL_ACTIVE_TECHNICIAN = """
SELECT ta.technician_id AS "technicianId", tech.display_name AS "displayName",
       tech.phone, ta.assigned_at AS "assignedAt"
FROM metalift.technical_assignments ta
JOIN metalift.user_accounts tech ON tech.id = ta.technician_id
WHERE ta.project_id = :project_id AND ta.status = 'ACTIVE' AND tech.is_active
ORDER BY ta.assigned_at DESC, ta.id DESC LIMIT 1
"""
