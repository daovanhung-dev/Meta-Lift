"""Các câu SQL phục vụ API này."""

SQL_001 = """
        SELECT
            (SELECT count(*) FROM metalift.contract_creation_requests
                WHERE status = 'PENDING') AS contracts,
            (SELECT count(*) FROM metalift.project_requests WHERE status = 'SUBMITTED') AS projects,
            (SELECT count(*) FROM metalift.schedule_change_requests
                WHERE status = 'PENDING') AS schedules,
            (SELECT count(*) FROM metalift.site_visits
                WHERE review_status = 'PENDING'
                    AND (gps_status = 'MISSING' OR distance_meters > 50)) AS locations,
            (SELECT count(*) FROM metalift.ai_instruction_requests
                WHERE status = 'WAITING') AS instructions,
            (SELECT count(*) FROM metalift.admin_notifications
                WHERE recipient_admin_id = :admin_id AND read_at IS NULL) AS notifications,
            clock_timestamp() AS as_of
        """
