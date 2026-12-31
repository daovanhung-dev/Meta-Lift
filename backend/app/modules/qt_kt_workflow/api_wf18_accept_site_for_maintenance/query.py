"""Các câu SQL của API quy trình kỹ thuật."""

UPDATE_SITE_WORKFLOWS_01 = """UPDATE metalift.site_workflows SET maintenance_accepted_at=:accepted,
           maintenance_accepted_by=:actor,updated_at=clock_timestamp()
           WHERE site_id=:site AND current_step=15 AND legacy_review_required=FALSE
           RETURNING site_id"""
