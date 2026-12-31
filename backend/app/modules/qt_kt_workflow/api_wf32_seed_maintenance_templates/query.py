"""Các câu SQL cho API nạp mẫu bảo trì BM-11 chuẩn."""

LOCK_KEY = """SELECT pg_advisory_xact_lock(hashtext(:lock_key))"""

FIND_ACTIVE_TEMPLATE = """
SELECT id, elevator_type AS "elevatorType", version, items, status,
       approved_by AS "approvedBy", approved_at AS "approvedAt"
FROM metalift.service_maintenance_templates
WHERE elevator_type = :type AND status = 'ACTIVE'
ORDER BY version DESC
LIMIT 1
"""

FIND_MAX_VERSION = """
SELECT COALESCE(max(version), 0) AS version
FROM metalift.service_maintenance_templates
WHERE elevator_type = :type
"""

INSERT_ACTIVE_TEMPLATE = """
INSERT INTO metalift.service_maintenance_templates
    (elevator_type, version, items, status, created_by, approved_by, approved_at)
VALUES (
    :type,
    :version,
    CAST(:items AS jsonb),
    'ACTIVE',
    :actor,
    :actor,
    clock_timestamp()
)
RETURNING id, elevator_type AS "elevatorType", version, items, status,
          approved_by AS "approvedBy", approved_at AS "approvedAt"
"""
