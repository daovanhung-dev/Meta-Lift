"""Các câu SQL của API quy trình kỹ thuật."""

SELECT_SITE_WORKFLOW_TASKS_01 = """SELECT id FROM metalift.site_workflow_tasks
           WHERE site_id=:site AND task_type=:type AND step_number=:step
             AND CAST(installment AS TEXT) IS NOT DISTINCT FROM CAST(:installment AS TEXT)
             AND assigned_to=:assignee AND status='ASSIGNED' LIMIT 1"""

INSERT_SITE_WORKFLOW_TASKS_02 = """INSERT INTO metalift.site_workflow_tasks
           (site_id,task_type,step_number,installment,assigned_to,created_by,instructions,
            payment_request_id)
           VALUES (:site,:type,:step,:installment,:assignee,:actor,:instructions,:payment_request)
           RETURNING id,task_type AS "taskType",step_number AS "stepNumber",installment,
                     assigned_to AS "assignedTo",created_by AS "createdBy",instructions,
                     status,created_at AS "createdAt",payment_request_id AS "paymentRequestId" """
