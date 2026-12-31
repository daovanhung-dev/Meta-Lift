"""Các câu SQL của API quy trình kỹ thuật."""

SELECT_SITE_WORKFLOW_EVIDENCE_01 = """SELECT count(*) AS total FROM metalift.site_workflow_evidence
                   WHERE site_id=:site AND evidence_type='DRAWING'
                     AND media_ref=ANY(CAST(:refs AS TEXT[]))"""

SELECT_SITE_WORKFLOW_EVIDENCE_02 = """SELECT count(*) AS total FROM metalift.site_workflow_evidence
                   WHERE site_id=:site AND evidence_type IN ('PHOTO','DOCUMENT')
                     AND media_ref=ANY(CAST(:refs AS TEXT[]))"""

SELECT_CONTRACTS_03 = """SELECT c.id,c.total_amount FROM metalift.contracts c
               LEFT JOIN metalift.contract_signing_records sr ON sr.contract_id=c.id
           WHERE c.project_id=:project AND c.status='SIGNED'
               ORDER BY sr.signed_at DESC NULLS LAST,c.id DESC LIMIT 1"""

UPDATE_SITE_WORKFLOW_STEPS_04 = """UPDATE metalift.site_workflow_steps SET status='COMPLETED',
           completed_at=clock_timestamp(),completed_by=:actor,reason=:reason,
           updated_at=clock_timestamp() WHERE site_id=:site AND step_number=:step
             AND status NOT IN ('COMPLETED','SKIPPED') RETURNING step_number"""

UPDATE_SITE_WORKFLOWS_05 = """UPDATE metalift.site_workflows SET current_step=:next,
           updated_at=clock_timestamp() WHERE site_id=:site"""

UPDATE_SITE_WORKFLOWS_06 = """
UPDATE metalift.site_workflows SET construction_started_at=clock_timestamp()
               WHERE site_id=:site"""

UPDATE_PROJECTS_07 = """UPDATE metalift.projects SET stage='CONSTRUCTION_TO_OH'
               WHERE id=:project AND stage='INITIAL_SURVEY'"""

UPDATE_SITE_WORKFLOWS_08 = """
UPDATE metalift.site_workflows SET address_confirmed_at=clock_timestamp(),
               address_confirmed_by=:actor,verified_address=:address,updated_at=clock_timestamp()
               WHERE site_id=:site"""

UPDATE_PROJECTS_09 = """UPDATE metalift.projects SET stage='INSTALLATION'
               WHERE id=:project AND stage IN ('INITIAL_SURVEY', 'CONSTRUCTION_TO_OH')"""

UPDATE_SITE_WORKFLOWS_10 = """
UPDATE metalift.site_workflows SET inspection_passed_at=clock_timestamp(),
               handed_over_at=clock_timestamp(),updated_at=clock_timestamp() WHERE site_id=:site"""

UPDATE_PROJECTS_11 = """UPDATE metalift.projects SET stage='INSTALLATION'
               WHERE id=:project AND stage IN ('HANDOVER','INITIAL_SURVEY','CONSTRUCTION_TO_OH')"""

UPDATE_SITE_WORKFLOWS_12 = """
UPDATE metalift.site_workflows SET service_accepted_at=clock_timestamp(),
               updated_at=clock_timestamp() WHERE site_id=:site"""

UPDATE_PROJECTS_13 = """UPDATE metalift.projects p SET stage='COMPLETED',
               completed_at=COALESCE(completed_at,clock_timestamp())
               WHERE p.id=:project AND NOT EXISTS (
                 SELECT 1 FROM metalift.site_workflows other
                 WHERE other.project_id=p.id AND other.service_accepted_at IS NULL
               )"""
