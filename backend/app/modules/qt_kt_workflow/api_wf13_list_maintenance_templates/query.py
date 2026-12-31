"""Các câu SQL của API quy trình kỹ thuật."""

SELECT_SERVICE_MAINTENANCE_TEMPLATES_01 = """
SELECT id,elevator_type AS "elevatorType",version,items,status,
                  created_at AS "createdAt",approved_at AS "approvedAt"
           FROM metalift.service_maintenance_templates
           WHERE CAST(:type AS TEXT) IS NULL OR elevator_type=:type
           ORDER BY elevator_type,version DESC"""
