"""Các câu SQL của API quy trình kỹ thuật."""

INSERT_SITE_WORKFLOW_ISSUES_01 = """INSERT INTO metalift.site_workflow_issues
           (site_id,reported_by,step_number,sequence_number,summary,resolution_owner,due_date,
            estimated_cost,gap_millimeters,evidence_refs)
           VALUES (:site,:actor,:step,:sequence,:summary,:owner,:due,:cost,:gap,
                   CAST(:evidence AS jsonb))
           RETURNING id,step_number AS "stepNumber",sequence_number AS "sequenceNumber",
             summary,resolution_owner AS "resolutionOwner",due_date AS "dueDate",status,
             estimated_cost AS "estimatedCost",gap_millimeters AS "gapMillimeters",
             evidence_refs AS "evidenceRefs" """
