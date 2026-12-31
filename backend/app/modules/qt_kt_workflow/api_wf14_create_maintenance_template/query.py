"""Các câu SQL của API quy trình kỹ thuật."""

SELECT_DATA_01 = """SELECT pg_advisory_xact_lock(hashtext(:lock_key))"""

SELECT_SERVICE_MAINTENANCE_TEMPLATES_02 = """SELECT COALESCE(max(version),0) AS version
           FROM metalift.service_maintenance_templates WHERE elevator_type=:type"""

INSERT_SERVICE_MAINTENANCE_TEMPLATES_03 = """INSERT INTO metalift.service_maintenance_templates
           (elevator_type,version,items,created_by)
           VALUES (:type,:version,CAST(:items AS jsonb),:actor)
           RETURNING id,elevator_type AS "elevatorType",version,items,status"""
