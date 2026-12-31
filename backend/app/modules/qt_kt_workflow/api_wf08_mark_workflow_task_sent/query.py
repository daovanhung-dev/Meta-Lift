"""Các câu SQL của API quy trình kỹ thuật."""

SELECT_SITE_WORKFLOW_TASKS_01 = """
SELECT id,task_type,step_number,installment,assigned_to,status,payment_request_id
           FROM metalift.site_workflow_tasks
           WHERE id=:task AND site_id=:site FOR UPDATE"""

SELECT_SITE_WORKFLOW_EVIDENCE_02 = """SELECT count(*) AS total FROM metalift.site_workflow_evidence
           WHERE site_id=:site AND evidence_type IN ('PHOTO','DOCUMENT','ZALO')
             AND media_ref=ANY(CAST(:refs AS TEXT[]))"""

UPDATE_SITE_WORKFLOW_TASKS_03 = """
UPDATE metalift.site_workflow_tasks SET status='SENT',sent_by=:actor,
           sent_at=:sent,external_reference=:reference,evidence_refs=CAST(:evidence AS jsonb),
           updated_at=clock_timestamp()
           WHERE id=:task AND site_id=:site AND status='ASSIGNED'
           RETURNING id,task_type AS "taskType",step_number AS "stepNumber",installment,
             sent_by AS "sentBy",sent_at AS "sentAt",external_reference AS "externalReference",
             evidence_refs AS "evidenceRefs",status"""

UPDATE_COMMERCIAL_PAYMENT_REQUESTS_04 = """UPDATE metalift.commercial_payment_requests
               SET status='SENT',sent_by=:actor,sent_at=:sent,evidence_refs=CAST(:evidence AS jsonb)
               WHERE id=:id AND status='ISSUED'
               RETURNING id,status,sent_at AS "sentAt" """
