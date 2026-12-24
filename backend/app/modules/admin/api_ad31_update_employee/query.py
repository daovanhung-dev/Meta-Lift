"""Các câu truy vấn cập nhật employee và thu hồi phiên."""

SQL_LOCK_EMPLOYEE = """
SELECT id, display_name, role, username, phone, is_active
FROM metalift.user_accounts
WHERE id = :employee_id AND role IN ('SALE', 'TECHNICIAN')
FOR UPDATE
"""

SQL_OUTSTANDING_WORK = """
SELECT 'LEAD' AS "resourceType", l.id AS "resourceId"
FROM metalift.leads l
WHERE :role = 'SALE' AND l.sale_id = :employee_id
UNION ALL
SELECT 'PROJECT', p.id
FROM metalift.projects p
WHERE :role = 'SALE' AND p.sale_id = :employee_id AND p.stage <> 'COMPLETED'
UNION ALL
SELECT 'ASSIGNMENT', ta.id
FROM metalift.technical_assignments ta
JOIN metalift.projects p ON p.id = ta.project_id
WHERE :role = 'TECHNICIAN' AND ta.technician_id = :employee_id
  AND ta.status = 'ACTIVE' AND p.stage <> 'COMPLETED'
UNION ALL
SELECT 'VISIT_SCHEDULE', vs.id
FROM metalift.visit_schedules vs
WHERE :role = 'TECHNICIAN' AND vs.technician_id = :employee_id
  AND vs.status = 'SCHEDULED'
  AND NOT EXISTS (SELECT 1 FROM metalift.site_visits v WHERE v.schedule_id = vs.id)
ORDER BY 1, 2
LIMIT 100
"""

SQL_UPDATE_EMPLOYEE = """
UPDATE metalift.user_accounts
SET display_name = :display_name, username = :username, phone = :phone,
    is_active = :is_active, updated_at = clock_timestamp()
WHERE id = :employee_id AND role IN ('SALE', 'TECHNICIAN')
RETURNING id AS "employeeId", display_name AS "displayName", role, username, phone,
          is_active AS "isActive", updated_at AS "updatedAt"
"""

SQL_REVOKE_REFRESH_SESSIONS = """
UPDATE metalift.auth_refresh_tokens
SET revoked_at = clock_timestamp()
WHERE user_id = :employee_id AND revoked_at IS NULL
"""

SQL_INSERT_EMPLOYEE_AUDIT = """
INSERT INTO metalift.audit_events
    (actor_id, actor_role, action, entity_type, entity_id, reason, changes)
VALUES (:actor_id, 'ADMIN', 'EMPLOYEE_UPDATED', 'USER_ACCOUNT', :employee_id,
        :reason, CAST(:changes AS jsonb))
"""
