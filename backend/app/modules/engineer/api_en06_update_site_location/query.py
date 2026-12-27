"""Truy vấn khóa và cập nhật vị trí Site, cùng lịch sử thay đổi."""

SQL_LOCK_SITE = """
SELECT s.id AS "siteId", s.project_id AS "projectId", s.address,
       s.latitude, s.longitude
FROM metalift.sites s
WHERE s.id = :site_id AND s.project_id = :project_id
FOR UPDATE
"""

SQL_ACTIVE_ASSIGNMENT = """
SELECT id FROM metalift.technical_assignments
WHERE project_id = :project_id AND technician_id = :technician_id AND status = 'ACTIVE'
FOR UPDATE
"""

SQL_UPDATE_SITE = """
UPDATE metalift.sites
SET address = :address, latitude = :latitude, longitude = :longitude,
    location_updated_at = clock_timestamp(), location_updated_by = :actor_id
WHERE id = :site_id AND project_id = :project_id
RETURNING id AS "siteId", project_id AS "projectId", address, latitude, longitude,
          location_updated_at AS "updatedAt", location_updated_by AS "updatedBy"
"""

SQL_INSERT_HISTORY = """
INSERT INTO metalift.site_location_history
    (site_id, project_id, previous_address, previous_latitude, previous_longitude,
     new_address, new_latitude, new_longitude, reason, actor_id)
VALUES (:site_id, :project_id, :previous_address, :previous_latitude, :previous_longitude,
        :new_address, :new_latitude, :new_longitude, :reason, :actor_id)
"""

SQL_AUDIT = """
INSERT INTO metalift.audit_events
    (actor_id, actor_role, action, entity_type, entity_id, reason, changes)
VALUES (:actor_id, 'TECHNICIAN', 'SITE_LOCATION_UPDATED', 'SITE', :site_id, :reason,
        jsonb_build_object('address', CAST(:address AS text),
                           'latitude', CAST(:latitude AS double precision),
                           'longitude', CAST(:longitude AS double precision)))
"""
