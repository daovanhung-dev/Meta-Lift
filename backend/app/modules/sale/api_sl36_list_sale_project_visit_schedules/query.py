"""Các câu SQL phục vụ API Sale."""

SQL_01 = (
    "FROM metalift.visit_schedules vs\n"
    "      JOIN metalift.sites s ON s.id = vs.site_id\n"
    "      LEFT JOIN metalift.user_accounts tech ON tech.id = "
    "vs.technician_id\n"
    "      WHERE vs.project_id = :project_id"
)


SQL_02 = (
    'SELECT vs.id AS "scheduleId", vs.site_id AS "siteId",\n'
    '          s.address AS "siteAddress", vs.technician_id AS '
    '"technicianId",\n'
    '          tech.display_name AS "technicianName", vs.scheduled_at AS '
    '"scheduledAt",\n'
    '          vs.purpose, vs.status, vs.created_at AS "createdAt" '
)


SQL_03 = " ORDER BY vs.scheduled_at ASC, vs.id ASC LIMIT :limit OFFSET :offset"


SQL_04 = "SELECT count(*) AS total "
