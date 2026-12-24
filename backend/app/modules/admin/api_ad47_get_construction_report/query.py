"""Truy vấn báo cáo OH, hiện trạng và Site thuộc Project."""

SQL_SITE = """
SELECT p.id AS "projectId", s.id AS "siteId", p.stage AS "projectStage"
FROM metalift.projects p JOIN metalift.sites s ON s.project_id = p.id
WHERE p.id = :project_id AND s.id = :site_id
"""
SQL_REPORT = """
SELECT r.id AS "reportId", r.project_id AS "projectId", r.site_id AS "siteId",
       r.site_visit_id AS "siteVisitId", r.submitted_by AS "preparedBy",
       r.completed_at AS "preparedAt", r.completed_at AS "submittedAt",
       r.oh_completed_at AS "completedAt", r.report_content AS conclusion,
       sc.measurements AS "measurementResults", sc.condition_notes AS "siteSpecification",
       jsonb_build_array(jsonb_build_object('siteVisitId', r.site_visit_id,
           'measurements', sc.measurements, 'status', sv.review_status)) AS "milestoneResults",
       '[]'::jsonb AS "evidenceRefs"
FROM metalift.construction_reports r
JOIN metalift.site_visits sv ON sv.id = r.site_visit_id
JOIN metalift.site_conditions sc ON sc.site_visit_id = r.site_visit_id
WHERE r.project_id = :project_id AND r.site_id = :site_id
"""
