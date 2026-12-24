"""Các câu SQL phục vụ API này."""

SQL_001 = """FROM metalift.schedule_change_requests r
        JOIN metalift.visit_schedules s ON s.id = r.schedule_id
        JOIN metalift.user_accounts a ON a.id = r.requester_id WHERE {_arg0}"""

SQL_002 = """
        SELECT r.id AS "requestId", r.schedule_id AS "scheduleId",
            r.project_id AS "projectId", r.requested_action AS "requestedAction",
            r.status, r.requested_at AS "requestedAt",
            jsonb_build_object('userId', r.requester_id, 'displayName', a.display_name,
                'role', r.requester_role) AS requester
        {_arg0}
        ORDER BY r.requested_at DESC, r.id LIMIT :limit OFFSET :offset
    """

SQL_003 = """SELECT count(*) AS total {_arg0}"""
