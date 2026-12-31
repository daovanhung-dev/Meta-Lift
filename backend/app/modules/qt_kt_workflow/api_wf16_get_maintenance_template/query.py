"""Các câu SQL của API quy trình kỹ thuật."""

SELECT_SERVICE_MAINTENANCE_TEMPLATES_01 = """
SELECT id,elevator_type AS "elevatorType",version,items,approved_at AS "approvedAt"
           FROM metalift.service_maintenance_templates
           WHERE elevator_type=:type AND status='ACTIVE'
           ORDER BY version DESC LIMIT 1"""
