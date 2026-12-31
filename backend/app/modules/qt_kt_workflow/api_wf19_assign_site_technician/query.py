"""Các câu SQL của API quy trình kỹ thuật."""

SELECT_CONTRACTS_01 = """SELECT c.id FROM metalift.contracts c
           LEFT JOIN metalift.contract_signing_records sr ON sr.contract_id=c.id
           WHERE c.project_id=:project AND c.status='SIGNED'
           ORDER BY sr.signed_at DESC NULLS LAST,c.id DESC LIMIT 1"""

SELECT_USER_ACCOUNTS_02 = """SELECT id FROM metalift.user_accounts
           WHERE id=:id AND role='TECHNICIAN' AND is_active FOR SHARE"""

UPDATE_SITE_WORKFLOW_ASSIGNMENTS_03 = """UPDATE metalift.site_workflow_assignments
               SET ended_at=clock_timestamp(),ended_by=:actor,reason=:reason,handover_notes=:notes
               WHERE site_id=:site AND ended_at IS NULL"""

INSERT_SITE_WORKFLOW_ASSIGNMENTS_04 = """
INSERT INTO metalift.site_workflow_assignments(site_id,technician_id,assigned_by,reason)
           VALUES (:site,:technician,:actor,:reason) RETURNING id"""

UPDATE_SITE_WORKFLOWS_05 = """UPDATE metalift.site_workflows SET technician_id=:technician,
           updated_at=clock_timestamp() WHERE site_id=:site"""
