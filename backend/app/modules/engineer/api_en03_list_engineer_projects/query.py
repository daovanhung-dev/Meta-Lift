"""Truy vấn Project hiện tại và lịch sử phân công Kỹ thuật."""

SQL_CTE = """
WITH latest_assignment AS (
    SELECT DISTINCT ON (ta.project_id)
           ta.id, ta.project_id, ta.technician_id, ta.status, ta.assigned_at
    FROM metalift.technical_assignments ta
    WHERE ta.technician_id = :technician_id
      AND (CAST(:assignment_status AS TEXT) IS NULL
           OR ta.status = CAST(:assignment_status AS TEXT))
    ORDER BY ta.project_id, ta.assigned_at DESC, ta.id DESC
)
"""

SQL_FROM = """
FROM latest_assignment la
JOIN metalift.projects p ON p.id = la.project_id
LEFT JOIN metalift.customers cu ON cu.id = p.customer_id
WHERE (CAST(:stage AS TEXT) IS NULL OR p.stage = CAST(:stage AS TEXT))
  AND (CAST(:search AS TEXT) IS NULL OR p.id::text ILIKE '%' || CAST(:search AS TEXT) || '%'
       OR coalesce(p.owner_service_name, cu.service_name, p.owner_full_name, cu.full_name, '')
          ILIKE '%' || CAST(:search AS TEXT) || '%'
       OR coalesce(p.owner_full_name, cu.full_name, '') ILIKE '%' || CAST(:search AS TEXT) || '%'
       OR coalesce(p.owner_address, cu.address, '') ILIKE '%' || CAST(:search AS TEXT) || '%')
"""

SQL_ROWS = (
    SQL_CTE
    + """
SELECT p.id AS "projectId",
       coalesce(p.owner_service_name, cu.service_name, p.owner_full_name,
                cu.full_name, p.id::text) AS "projectName",
       p.stage,
       jsonb_build_object(
           'displayName', coalesce(p.owner_full_name, cu.full_name, ''),
           'phone', coalesce(p.owner_phone, cu.phone, '')
       ) AS owner,
       (SELECT count(*) FROM metalift.sites s WHERE s.project_id = p.id) AS "siteCount",
       jsonb_build_object('assignmentId', la.id, 'technicianId', la.technician_id,
           'status', la.status, 'assignedAt', la.assigned_at) AS "activeAssignment",
       (SELECT jsonb_build_object('scheduleId', vs.id, 'siteId', vs.site_id,
           'siteAddress', s.address, 'scheduledAt', vs.scheduled_at,
           'purpose', vs.purpose, 'status', vs.status)
        FROM metalift.visit_schedules vs
        JOIN metalift.sites s ON s.id = vs.site_id
        WHERE vs.project_id = p.id AND vs.status = 'SCHEDULED'
        ORDER BY vs.scheduled_at, vs.id LIMIT 1) AS "nextVisit",
       p.updated_at AS "updatedAt"
"""
    + SQL_FROM
    + """
ORDER BY p.updated_at DESC, p.id DESC LIMIT :limit OFFSET :offset
"""
)

SQL_COUNT = SQL_CTE + "SELECT count(*) AS total " + SQL_FROM
