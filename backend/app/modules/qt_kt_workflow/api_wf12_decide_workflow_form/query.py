"""Các câu SQL của API quy trình kỹ thuật."""

UPDATE_SITE_WORKFLOW_FORMS_01 = """
UPDATE metalift.site_workflow_forms SET status=:status,decided_by=:actor,
           decided_at=clock_timestamp(),decision_reason=:reason,updated_at=clock_timestamp()
           WHERE site_id=:site AND form_code=:code AND sequence_number=:sequence
             AND status='SUBMITTED' AND version=(SELECT max(version)
                 FROM metalift.site_workflow_forms
                 WHERE site_id=:site AND form_code=:code AND sequence_number=:sequence)
           RETURNING id"""

UPDATE_SITE_WORKFLOWS_02 = """
UPDATE metalift.site_workflows SET production_approved_at=clock_timestamp(),
               production_approved_by=:actor,updated_at=clock_timestamp() WHERE site_id=:site"""
