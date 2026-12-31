"""Các câu SQL của API quy trình kỹ thuật."""

UPDATE_SITE_WORKFLOW_ISSUES_01 = """
UPDATE metalift.site_workflow_issues SET status=CAST(:status AS text),
           resolution_owner=:owner,due_date=:due,actual_cost=:cost,
           completed_at=CASE WHEN CAST(:status AS text)='DONE'
                             THEN COALESCE(completed_at,clock_timestamp())
                             ELSE NULL END,
           updated_at=clock_timestamp()
           WHERE id=:issue AND site_id=:site
           RETURNING id,status,resolution_owner AS "resolutionOwner",due_date AS "dueDate",
             actual_cost AS "actualCost",completed_at AS "completedAt" """
