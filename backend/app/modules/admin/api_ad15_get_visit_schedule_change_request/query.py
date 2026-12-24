"""Các câu SQL phục vụ API này."""

SQL_001 = """
        SELECT id AS "scheduleId", site_id AS "siteId", project_id AS "projectId",
            technician_id AS "technicianId", scheduled_at AS "scheduledAt", purpose,
            status, replaces_schedule_id AS "replacesScheduleId"
        FROM metalift.visit_schedules WHERE id = :schedule_id
        """

SQL_002 = """
        SELECT r.id AS "requestId", r.schedule_id AS "scheduleId",
            r.project_id AS "projectId", r.requested_action AS "requestedAction",
            r.status, r.requested_at AS "requestedAt",
            jsonb_build_object('userId', r.requester_id, 'displayName', a.display_name,
                'role', r.requester_role) AS requester
        FROM metalift.schedule_change_requests r
        JOIN metalift.user_accounts a ON a.id = r.requester_id
        WHERE r.id = :request_id
        """

SQL_003 = """
        SELECT reason, requested_datetime AS "requestedDateTime"
        FROM metalift.schedule_change_requests WHERE id = :id
        """
