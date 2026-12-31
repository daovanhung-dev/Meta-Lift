"""Các câu SQL của API nghiệp vụ kỹ thuật."""

SQL_01 = """SELECT v.id, v.project_id, v.site_id, v.technician_id, v.status, vs.purpose
               FROM metalift.site_visits v JOIN metalift.visit_schedules vs ON vs.id = v.schedule_id
               WHERE v.id = :site_visit_id FOR UPDATE OF v"""

SQL_02 = """SELECT id FROM metalift.site_conditions WHERE site_visit_id = :visit_id"""

SQL_03 = """INSERT INTO metalift.construction_reports
               (project_id, site_id, site_visit_id, oh_completed_at, report_content, submitted_by)
               VALUES (:project_id, :site_id, :visit_id, :oh_completed_at, :content, :actor_id)
               RETURNING id AS "reportId", project_id AS "projectId", site_id AS "siteId",
                         site_visit_id AS "siteVisitId", oh_completed_at AS "ohCompletedAt",
                         report_content AS "reportContent", submitted_by AS "technicianId",
                         completed_at AS "completedAt" """

SQL_04 = """UPDATE metalift.projects p SET stage = 'INSTALLATION'
               WHERE p.id = :project_id AND NOT EXISTS (
                   SELECT 1 FROM metalift.sites s
                   WHERE s.project_id = p.id AND NOT EXISTS (
                       SELECT 1 FROM metalift.construction_reports r WHERE r.site_id = s.id))"""
