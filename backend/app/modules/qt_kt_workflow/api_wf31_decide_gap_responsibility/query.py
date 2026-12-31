"""Các câu SQL của API quy trình kỹ thuật."""

SELECT_SITE_WORKFLOW_ISSUES_01 = """SELECT gap_millimeters,step_number,sequence_number
           FROM metalift.site_workflow_issues WHERE id=:id AND site_id=:site FOR UPDATE"""

SELECT_SITE_WORKFLOW_NOTICES_02 = """
SELECT id,step_number AS "stepNumber",sequence_number AS "sequenceNumber",
                  recipient_group AS "recipientGroup",message,sent_at AS "sentAt",
                  sent_by AS "sentBy",evidence_refs AS "evidenceRefs"
           FROM metalift.site_workflow_notices
           WHERE site_id=:site AND step_number BETWEEN 3 AND 5
           ORDER BY step_number,sequence_number,sent_at,id"""

UPDATE_SITE_WORKFLOW_ISSUES_03 = """
UPDATE metalift.site_workflow_issues SET gap_responsibility=:responsibility,
           gap_decided_by=:actor,gap_decision_reason=:reason,updated_at=clock_timestamp()
           WHERE id=:issue AND site_id=:site"""
