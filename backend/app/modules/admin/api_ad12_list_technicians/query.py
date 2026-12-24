"""Các câu SQL phục vụ API này."""

SQL_001 = """SELECT id AS "technicianId", display_name AS "displayName",
            (SELECT count(*) FROM metalift.technical_assignments ta
             JOIN metalift.projects p ON p.id = ta.project_id
             WHERE ta.technician_id = metalift.user_accounts.id AND ta.status = 'ACTIVE'
               AND p.stage <> 'COMPLETED')
                AS "activeProjectCount",
            (SELECT count(*) FROM metalift.visit_schedules vs
             WHERE vs.technician_id = metalift.user_accounts.id AND vs.status = 'SCHEDULED'
               AND vs.scheduled_at >= clock_timestamp()) AS "upcomingVisitCount",
            (SELECT count(*) FROM metalift.visit_schedules vs
             WHERE vs.technician_id = metalift.user_accounts.id AND vs.status = 'SCHEDULED'
               AND vs.scheduled_at < clock_timestamp()
               AND NOT EXISTS (SELECT 1 FROM metalift.site_visits v WHERE v.schedule_id = vs.id))
                AS "overdueVisitCount",
            (SELECT jsonb_build_object('scheduleId', vs.id, 'projectId', vs.project_id,
                 'siteId', vs.site_id, 'scheduledAt', vs.scheduled_at, 'purpose', vs.purpose)
             FROM metalift.visit_schedules vs
             WHERE vs.technician_id = metalift.user_accounts.id AND vs.status = 'SCHEDULED'
               AND vs.scheduled_at >= clock_timestamp()
             ORDER BY vs.scheduled_at, vs.id LIMIT 1) AS "nextVisitSchedule",
            'UNKNOWN'::text AS availability,
            NULL::jsonb AS skills,
            NULL::jsonb AS "supportedSiteTypes",
            (SELECT avg(f.rating) FROM metalift.visit_feedback f
             WHERE f.technician_id = metalift.user_accounts.id) AS "feedbackAverage",
            (SELECT count(*) FROM metalift.visit_feedback f
             WHERE f.technician_id = metalift.user_accounts.id) AS "feedbackCount"
            FROM metalift.user_accounts WHERE {_arg0}
            ORDER BY display_name, id LIMIT :limit OFFSET :offset"""

SQL_002 = """SELECT count(*) AS total FROM metalift.user_accounts WHERE {_arg0}"""
