"""Các câu SQL của API quy trình kỹ thuật."""

SELECT_SITE_WORKFLOW_STEPS_01 = """
SELECT step_number AS "stepNumber",status,completed_at AS "completedAt",
                  completed_by AS "completedBy",reason
           FROM metalift.site_workflow_steps WHERE site_id=:site ORDER BY step_number"""

SELECT_SITE_WORKFLOW_FORMS_02 = """
SELECT id AS "formId",form_code AS "formCode",sequence_number AS "sequenceNumber",
                  version,status,payload,submitted_at AS "submittedAt",decided_at AS "decidedAt",
                  decision_reason AS "decisionReason"
           FROM metalift.site_workflow_forms WHERE site_id=:site
           ORDER BY form_code,sequence_number,version DESC"""

SELECT_SITE_WORKFLOW_EVENTS_03 = """SELECT event_type AS "eventType",step_number AS "stepNumber",
                  actor_id AS "actorId",details,occurred_at AS "occurredAt"
           FROM metalift.site_workflow_events WHERE site_id=:site
           ORDER BY occurred_at DESC LIMIT 100"""

SELECT_SITE_WORKFLOW_NOTICES_04 = """
SELECT id,step_number AS "stepNumber",sequence_number AS "sequenceNumber",
                  recipient_group AS "recipientGroup",
                  message,sent_at AS "sentAt",sent_by AS "sentBy",evidence_refs AS "evidenceRefs"
           FROM metalift.site_workflow_notices WHERE site_id=:site ORDER BY sent_at DESC"""

SELECT_SITE_WORKFLOW_DELIVERIES_05 = """
SELECT id,delivery_type AS "deliveryType",sequence_number AS "sequenceNumber",
                  arrived_at AS "arrivedAt",recorded_by AS "recordedBy",
                  evidence_refs AS "evidenceRefs"
           FROM metalift.site_workflow_deliveries
           WHERE site_id=:site ORDER BY arrived_at,delivery_type,sequence_number"""

SELECT_SITE_WORKFLOW_TASKS_06 = """
SELECT t.id,t.task_type AS "taskType",t.step_number AS "stepNumber",
                  t.installment,t.assigned_to AS "assignedTo",
                  assigned.display_name AS "assignedName",
                  t.created_by AS "createdBy",creator.display_name AS "createdByName",
                  t.instructions,t.status,t.sent_by AS "sentBy",sender.display_name AS "sentByName",
                  t.sent_at AS "sentAt",t.external_reference AS "externalReference",
                  t.evidence_refs AS "evidenceRefs",t.created_at AS "createdAt",
                  (t.assigned_to=:actor) AS "assignedToViewer"
           FROM metalift.site_workflow_tasks t
           JOIN metalift.user_accounts assigned ON assigned.id=t.assigned_to
           JOIN metalift.user_accounts creator ON creator.id=t.created_by
           LEFT JOIN metalift.user_accounts sender ON sender.id=t.sent_by
           WHERE t.site_id=:site ORDER BY t.created_at DESC,t.id"""

SELECT_SITE_WORKFLOW_ISSUES_07 = """
SELECT id,step_number AS "stepNumber",sequence_number AS "sequenceNumber",
                  summary,"resolution_owner" AS "resolutionOwner",due_date AS "dueDate",
                  status,estimated_cost AS "estimatedCost",actual_cost AS "actualCost",
                  gap_millimeters AS "gapMillimeters",gap_responsibility AS "gapResponsibility",
                  gap_decision_reason AS "gapDecisionReason",evidence_refs AS "evidenceRefs",
                  completed_at AS "completedAt"
           FROM metalift.site_workflow_issues WHERE site_id=:site ORDER BY created_at DESC"""

SELECT_SITE_WORKFLOW_LEGACY_SNAPSHOTS_08 = """
SELECT source_snapshot AS "sourceSnapshot",captured_at AS "capturedAt"
               FROM metalift.site_workflow_legacy_snapshots WHERE site_id=:site"""

SELECT_SITE_WORKFLOW_EVENTS_09 = """SELECT actor_id AS "actorId",occurred_at AS "reviewedAt",details
           FROM metalift.site_workflow_events WHERE site_id=:site AND event_type='ISSUE_UPDATED'
           AND details->>'review'='BM-10' ORDER BY occurred_at DESC LIMIT 1"""
