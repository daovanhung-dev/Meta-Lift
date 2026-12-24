"""Truy vấn địa chỉ và tọa độ Site của Project được giao."""

SQL_SITE_LOCATION = """
SELECT p.id AS "projectId", s.id AS "siteId", s.address, s.latitude, s.longitude,
       coalesce(s.location_updated_at, s.created_at) AS "updatedAt",
       s.location_updated_by AS "updatedBy"
FROM metalift.sites s
JOIN metalift.projects p ON p.id = s.project_id
WHERE p.id = :project_id AND s.id = :site_id
"""
