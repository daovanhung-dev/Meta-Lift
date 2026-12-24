"""Các câu SQL phục vụ API này."""

SQL_001 = """
        FROM metalift.projects p
        JOIN metalift.user_accounts sale ON sale.id = p.sale_id
        LEFT JOIN LATERAL (
            SELECT ta.technician_id FROM metalift.technical_assignments ta
            WHERE ta.project_id = p.id AND ta.status = 'ACTIVE' LIMIT 1
        ) active ON TRUE
        WHERE {_arg0}
    """

SQL_002 = """
        SELECT p.id AS "projectId", p.created_at AS "createdAt", p.stage,
            jsonb_build_object('saleId', p.sale_id, 'displayName', sale.display_name) AS sale,
            (SELECT jsonb_build_object('assignmentId', ta.id, 'requestId', ta.request_id,
                'projectId', ta.project_id,
                'technician', jsonb_build_object('technicianId', ta.technician_id,
                    'displayName', technician.display_name),
                'assignedBy', ta.assigned_by, 'assignedAt', ta.assigned_at,
                'status', ta.status, 'reason', ta.reason)
             FROM metalift.technical_assignments ta
             JOIN metalift.user_accounts technician ON technician.id = ta.technician_id
             WHERE ta.project_id = p.id AND ta.status = 'ACTIVE' LIMIT 1) AS "activeAssignment",
            (SELECT jsonb_build_object('scheduleId', vs.id, 'siteId', vs.site_id,
                'projectId', vs.project_id, 'technicianId', vs.technician_id,
                'scheduledAt', vs.scheduled_at, 'purpose', vs.purpose, 'status', vs.status,
                'replacesScheduleId', vs.replaces_schedule_id)
             FROM metalift.visit_schedules vs
             WHERE vs.project_id = p.id AND vs.status = 'SCHEDULED'
                AND vs.scheduled_at >= clock_timestamp()
             ORDER BY vs.scheduled_at LIMIT 1) AS "nextVisitSchedule"
        {_arg0}
        ORDER BY p.created_at DESC, p.id LIMIT :limit OFFSET :offset
    """

SQL_003 = """SELECT count(*) AS total {_arg0}"""
