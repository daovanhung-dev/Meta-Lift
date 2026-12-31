"""Các câu SQL của API bảo trì."""

SQL_01 = """SELECT ss.id AS "serviceScheduleId",ss.project_id AS "projectId",
        ss.scheduled_at AS "serviceDate",ss.status,a.display_name AS "technicianName",
        ss.completed_at AS "completedAt",s.address,r.notes,
        (SELECT jsonb_build_object(
            'feedbackId',sf.id,'serviceScheduleId',sf.service_schedule_id,
            'rating',sf.rating,'comment',sf.comment,'submittedAt',sf.submitted_at)
         FROM metalift.service_feedback sf
         WHERE sf.service_schedule_id=ss.id AND sf.customer_id=:actor
         ORDER BY sf.submitted_at DESC,sf.id DESC LIMIT 1) AS "myFeedback"
        FROM metalift.service_schedules ss JOIN metalift.sites s ON s.id=ss.site_id
        JOIN metalift.project_customer_links l ON l.project_id=ss.project_id
        LEFT JOIN metalift.user_accounts a ON a.id=ss.technician_id
        LEFT JOIN metalift.service_records r ON r.schedule_id=ss.id
        WHERE ss.project_id=:project AND l.customer_account_id=:actor
        ORDER BY ss.scheduled_at DESC LIMIT 100"""
