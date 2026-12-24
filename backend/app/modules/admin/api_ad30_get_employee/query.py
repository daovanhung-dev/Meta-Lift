"""Các câu truy vấn hồ sơ và hoạt động nhân viên."""

SQL_EMPLOYEE = """
SELECT a.id AS "employeeId", a.display_name AS "displayName", a.role,
       a.username, a.phone, a.is_active AS "isActive", a.created_at AS "createdAt",
       a.updated_at AS "updatedAt", a.last_login_at AS "lastActivityAt",
       CASE WHEN a.role = 'SALE' THEN
         (SELECT count(*) FROM metalift.leads l WHERE l.sale_id = a.id
          AND (CAST(:from_at AS TIMESTAMPTZ) IS NULL OR l.created_at >= :from_at)
          AND (CAST(:to_at AS TIMESTAMPTZ) IS NULL OR l.created_at < :to_at))
         ELSE NULL END AS "leadCount",
       CASE WHEN a.role = 'SALE' THEN
         (SELECT count(*) FROM metalift.projects p
          WHERE p.sale_id = a.id AND p.stage <> 'COMPLETED')
         WHEN a.role = 'TECHNICIAN' THEN
         (SELECT count(*) FROM metalift.technical_assignments ta
          JOIN metalift.projects p ON p.id = ta.project_id
          WHERE ta.technician_id = a.id AND ta.status = 'ACTIVE'
            AND p.stage <> 'COMPLETED')
         ELSE NULL END AS "activeProjectCount",
       CASE WHEN a.role = 'TECHNICIAN' THEN
         (SELECT count(*) FROM metalift.visit_schedules vs
          WHERE vs.technician_id = a.id AND vs.status = 'SCHEDULED'
            AND vs.scheduled_at >= clock_timestamp())
         ELSE NULL END AS "upcomingVisitCount",
       CASE WHEN a.role = 'TECHNICIAN' THEN
         (SELECT count(*) FROM metalift.visit_schedules vs
          WHERE vs.technician_id = a.id AND vs.status = 'SCHEDULED'
            AND vs.scheduled_at < clock_timestamp()
            AND NOT EXISTS (SELECT 1 FROM metalift.site_visits v WHERE v.schedule_id = vs.id))
         ELSE NULL END AS "overdueVisitCount",
       CASE WHEN a.role = 'TECHNICIAN' THEN
         (SELECT avg(f.rating) FROM metalift.visit_feedback f WHERE f.technician_id = a.id
          AND (CAST(:from_at AS TIMESTAMPTZ) IS NULL OR f.submitted_at >= :from_at)
          AND (CAST(:to_at AS TIMESTAMPTZ) IS NULL OR f.submitted_at < :to_at))
         ELSE NULL END AS "feedbackAverage",
       CASE WHEN a.role = 'TECHNICIAN' THEN
         (SELECT count(*) FROM metalift.visit_feedback f WHERE f.technician_id = a.id
          AND (CAST(:from_at AS TIMESTAMPTZ) IS NULL OR f.submitted_at >= :from_at)
          AND (CAST(:to_at AS TIMESTAMPTZ) IS NULL OR f.submitted_at < :to_at))
         ELSE NULL END AS "feedbackCount"
       ,CASE WHEN a.role = 'SALE' THEN
         (SELECT avg(ce.score) FROM metalift.care_evaluations ce WHERE ce.sale_id = a.id
          AND (CAST(:from_at AS TIMESTAMPTZ) IS NULL OR ce.evaluated_at >= :from_at)
          AND (CAST(:to_at AS TIMESTAMPTZ) IS NULL OR ce.evaluated_at < :to_at))
         ELSE NULL END AS "careEvaluationAverage",
       CASE WHEN a.role = 'SALE' THEN
         (SELECT count(*) FROM metalift.care_evaluations ce WHERE ce.sale_id = a.id
          AND (CAST(:from_at AS TIMESTAMPTZ) IS NULL OR ce.evaluated_at >= :from_at)
          AND (CAST(:to_at AS TIMESTAMPTZ) IS NULL OR ce.evaluated_at < :to_at))
         ELSE NULL END AS "careEvaluationCount"
FROM metalift.user_accounts a
WHERE a.id = :employee_id AND a.role IN ('SALE', 'TECHNICIAN')
"""
