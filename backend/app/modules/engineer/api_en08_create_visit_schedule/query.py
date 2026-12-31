"""Các câu SQL của API nghiệp vụ kỹ thuật."""

SQL_01 = """SELECT id, latitude, longitude FROM metalift.sites
               WHERE id = :site_id AND project_id = :project_id FOR UPDATE"""

SQL_02 = """SELECT id FROM metalift.visit_schedules
               WHERE site_id = :site_id AND project_id = :project_id
                 AND purpose = :purpose AND scheduled_at = :scheduled_at
                 AND status = 'SCHEDULED' LIMIT 1"""

SQL_03 = """SELECT stage FROM metalift.projects WHERE id = :project_id FOR UPDATE"""

SQL_04 = """INSERT INTO metalift.visit_schedules
               (site_id, project_id, technician_id, scheduled_at, purpose)
               VALUES (:site_id, :project_id, :technician_id, :scheduled_at, :purpose)
               RETURNING id AS "scheduleId", site_id AS "siteId", project_id AS "projectId",
                         technician_id AS "technicianId", scheduled_at AS "scheduledAt",
                         purpose, status, created_at AS "createdAt" """

SQL_05 = """SELECT rs.status,
                          coalesce(jsonb_agg(ro.scheduled_date ORDER BY ro.scheduled_date),
                                   '[]'::jsonb) AS "dueLocalDates",
                          coalesce(jsonb_agg(ro.scheduled_date ORDER BY ro.scheduled_date)
                              FILTER (WHERE ro.status = 'SENT'), '[]'::jsonb)
                              AS "sentLocalDates"
                   FROM metalift.reminder_series rs
                   LEFT JOIN metalift.reminder_outbox ro ON ro.series_id = rs.id
                   WHERE rs.schedule_id = :schedule_id AND rs.status = 'ACTIVE'
                   GROUP BY rs.id, rs.status"""

SQL_06 = """INSERT INTO metalift.sale_notifications
                   (recipient_sale_id, kind, message, reference_type, reference_id)
                   SELECT p.sale_id, 'INITIAL_SURVEY_SCHEDULED',
                          'Lịch khảo sát ban đầu đã được lên lịch cho dự án.',
                          'VISIT_SCHEDULE', :schedule_id
                   FROM metalift.projects p WHERE p.id = :project_id
                   ON CONFLICT DO NOTHING"""

SQL_07 = """INSERT INTO metalift.engineer_notifications
               (recipient_technician_id, kind, message, reference_type, reference_id)
               VALUES (:technician_id, 'VISIT_SCHEDULED',
                       'Lịch công trình mới đã được tạo.', 'VISIT_SCHEDULE', :schedule_id)"""
