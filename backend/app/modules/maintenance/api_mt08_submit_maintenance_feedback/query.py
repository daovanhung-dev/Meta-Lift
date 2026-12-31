"""Các câu SQL của API bảo trì."""

SQL_01 = """SELECT ss.id,ss.status,ss.technician_id,cu.display_name AS "customerDisplayName"
        FROM metalift.service_schedules ss
        JOIN metalift.project_customer_links l ON l.project_id=ss.project_id
        JOIN metalift.user_accounts cu ON cu.id=l.customer_account_id
        WHERE ss.project_id=:project AND ss.id=:schedule_id
          AND l.customer_account_id=:actor
        FOR UPDATE OF ss"""

SQL_02 = """INSERT INTO metalift.service_feedback
           (service_schedule_id,project_id,technician_id,customer_id,
            customer_display_name,rating,comment)
           VALUES (:schedule_id,:project,:technician_id,:actor,
                   :customer_display_name,:rating,:comment)
           ON CONFLICT (service_schedule_id,customer_id) DO NOTHING
           RETURNING id AS "feedbackId",service_schedule_id AS "serviceScheduleId",
                     project_id AS "projectId",technician_id AS "technicianId",
                     rating,comment,submitted_at AS "submittedAt" """
