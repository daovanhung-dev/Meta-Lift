"""Các câu SQL của API nghiệp vụ kỹ thuật."""

SQL_01 = """SELECT id, project_id, site_id, technician_id, purpose, status
               FROM metalift.visit_schedules WHERE id = :schedule_id FOR UPDATE"""

SQL_02 = """INSERT INTO metalift.site_visits
               (schedule_id, project_id, site_id, technician_id, gps_status,
                review_status, visited_at, status)
               VALUES (:schedule_id, :project_id, :site_id, :technician_id, 'MISSING',
                       :review_status, coalesce(:visited_at, clock_timestamp()), 'IN_PROGRESS')
               RETURNING id AS "siteVisitId", project_id AS "projectId", site_id AS "siteId",
                         schedule_id AS "scheduleId", technician_id AS "technicianId",
                         visited_at AS "visitedAt", gps_status AS "gpsStatus",
                         review_status AS "reviewStatus", status"""
