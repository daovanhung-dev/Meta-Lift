"""Các câu SQL của API quy trình kỹ thuật."""

INSERT_SITE_WORKFLOW_NOTICES_01 = """INSERT INTO metalift.site_workflow_notices
           (site_id,step_number,sequence_number,recipient_group,message,sent_at,sent_by,evidence_refs)
           VALUES (:site,:step,:sequence,:group,:message,:sent,:actor,CAST(:evidence AS jsonb))
           RETURNING id,step_number AS "stepNumber",sequence_number AS "sequenceNumber",
             recipient_group AS "recipientGroup",
             message,sent_at AS "sentAt",evidence_refs AS "evidenceRefs" """
