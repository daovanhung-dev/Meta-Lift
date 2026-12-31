"""Các câu SQL của API nghiệp vụ kỹ thuật."""

SQL_01 = """SELECT vs.id, vs.project_id, vs.site_id, vs.technician_id,
                      vs.scheduled_at, vs.purpose, vs.status, vs.replaces_schedule_id,
                      vs.created_at
               FROM metalift.visit_schedules vs
               WHERE vs.id = :schedule_id FOR UPDATE"""

SQL_02 = """SELECT rs.status,
                      coalesce(jsonb_agg(ro.scheduled_date ORDER BY ro.scheduled_date)
                          FILTER (WHERE ro.id IS NOT NULL), '[]'::jsonb) AS "dueLocalDates",
                      coalesce(jsonb_agg(ro.scheduled_date ORDER BY ro.scheduled_date)
                          FILTER (WHERE ro.status = 'SENT'), '[]'::jsonb) AS "sentLocalDates"
               FROM metalift.reminder_series rs
               LEFT JOIN metalift.reminder_outbox ro ON ro.series_id = rs.id
               WHERE rs.schedule_id = :schedule_id
               GROUP BY rs.id, rs.status"""

SQL_03 = """SELECT id FROM metalift.site_visits WHERE schedule_id = :schedule_id"""

SQL_04 = """INSERT INTO metalift.schedule_change_requests
               (schedule_id, project_id, requested_action, requester_id, requester_role,
                reason, requested_datetime)
               VALUES (:schedule_id, :project_id, :action, :requester_id, 'TECHNICIAN',
                       :reason, :requested_datetime)
               RETURNING id AS "requestId", schedule_id AS "scheduleId",
                         project_id AS "projectId", requested_action AS "requestedAction",
                         status, requested_at AS "requestedAt",
                         requested_datetime AS "requestedDateTime", reason,
                         decision_reason AS "decisionReason" """

SQL_05 = """INSERT INTO metalift.admin_notifications
               (recipient_admin_id, kind, message, related_entity_type, related_entity_id)
               SELECT a.id, 'SCHEDULE_CHANGE_REQUEST',
                      'Kỹ thuật gửi yêu cầu đổi hoặc hủy lịch khảo sát.',
                      'SCHEDULE_CHANGE_REQUEST', :request_id
               FROM metalift.user_accounts a
               WHERE a.role = 'ADMIN' AND a.admin_scope = 'GLOBAL' AND a.is_active"""
