"""Các câu SQL của API quy trình kỹ thuật."""

UPDATE_SITE_WORKFLOWS_01 = """UPDATE metalift.site_workflows SET planned_measurement_floors=:floors,
           measurement_plan_approved_by=:actor,measurement_plan_approved_at=clock_timestamp(),
           updated_at=clock_timestamp() WHERE site_id=:site"""
