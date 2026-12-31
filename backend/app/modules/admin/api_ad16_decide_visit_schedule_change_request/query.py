"""Các câu SQL phục vụ API này."""

SQL_001 = """SELECT * FROM metalift.schedule_change_requests WHERE id = :id FOR UPDATE"""

SQL_002 = """SELECT * FROM metalift.visit_schedules WHERE id = :id FOR UPDATE"""

SQL_003 = """
            UPDATE metalift.schedule_change_requests SET status = :status,
                decision_reason = :reason, decided_by = :actor_id,
                decided_at = clock_timestamp()
            WHERE id = :id
            """

SQL_004 = """
                UPDATE metalift.visit_schedules SET status = 'SUPERSEDED'
                WHERE id = :id AND status = 'SCHEDULED'
                RETURNING id
                """

SQL_005 = """
                UPDATE metalift.reminder_series SET status = 'SUPERSEDED'
                WHERE schedule_id = :schedule_id AND status = 'ACTIVE'
                """

SQL_006 = """
                UPDATE metalift.reminder_outbox SET status = 'SUPERSEDED'
                WHERE series_id IN (SELECT id FROM metalift.reminder_series
                    WHERE schedule_id = :schedule_id) AND status = 'PENDING'
                """

SQL_007 = """
                INSERT INTO metalift.visit_schedules
                    (site_id, project_id, technician_id, scheduled_at, purpose,
                        status, replaces_schedule_id)
                VALUES (:site_id, :project_id, :technician_id, :scheduled_at,
                    :purpose, 'SCHEDULED', :original_id)
                RETURNING id AS "scheduleId", site_id AS "siteId", project_id AS "projectId",
                    technician_id AS "technicianId", scheduled_at AS "scheduledAt", purpose,
                    status, replaces_schedule_id AS "replacesScheduleId"
                """

SQL_008 = """
                    INSERT INTO metalift.reminder_series (schedule_id)
                    VALUES (:schedule_id) RETURNING id
                    """

SQL_009 = """
                UPDATE metalift.visit_schedules SET status = 'CANCELLED'
                WHERE id = :id AND status = 'SCHEDULED' RETURNING id
                """

SQL_010 = """
                UPDATE metalift.reminder_series SET status = 'SUPERSEDED'
                WHERE schedule_id = :schedule_id AND status = 'ACTIVE'
                """

SQL_011 = """
                UPDATE metalift.reminder_outbox SET status = 'SUPERSEDED'
                WHERE series_id IN (SELECT id FROM metalift.reminder_series
                    WHERE schedule_id = :schedule_id) AND status = 'PENDING'
                """

SQL_012 = """
                            INSERT INTO metalift.reminder_outbox
                                (series_id, recipient_user_id, scheduled_date)
                            VALUES (:series_id, :recipient_id, :scheduled_date)
                            ON CONFLICT (series_id, recipient_user_id, scheduled_date) DO NOTHING
                            """


VIEW__DECIDE_SCHEDULE_COMMAND_1 = (
    "INSERT INTO metalift.engineer_notifications\n"
    "               (recipient_technician_id, kind, message, "
    "reference_type, reference_id)\n"
    "               VALUES (:technician_id, 'SCHEDULE_DECISION',\n"
    "                       'Admin đã xử lý yêu cầu đổi hoặc hủy lịch.',\n"
    "                       'SCHEDULE_CHANGE_REQUEST', :request_id)"
)
