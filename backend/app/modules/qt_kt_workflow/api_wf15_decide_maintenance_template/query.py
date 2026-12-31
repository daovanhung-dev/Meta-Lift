"""Các câu SQL của API quy trình kỹ thuật."""

UPDATE_SERVICE_MAINTENANCE_TEMPLATES_01 = """UPDATE metalift.service_maintenance_templates
           SET status=:status,approved_by=CASE WHEN :approved THEN :actor ELSE NULL END,
             approved_at=CASE WHEN :approved THEN clock_timestamp() ELSE NULL END
           WHERE id=:id AND status='DRAFT'
           RETURNING id,elevator_type AS "elevatorType",version,items,status"""
