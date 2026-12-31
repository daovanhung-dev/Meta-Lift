"""Các câu SQL của API bảo trì."""

SQL_01 = """SELECT user_id FROM metalift.staff_responsibilities
           WHERE user_id=:actor AND responsibility='MAINTENANCE' AND revoked_at IS NULL"""

SQL_02 = """SELECT COALESCE(sw.maintenance_accepted_at,sw.service_accepted_at) AS accepted_at
        FROM metalift.sites s
        JOIN metalift.projects p ON p.id=s.project_id
        JOIN metalift.site_workflows sw ON sw.site_id=s.id
        JOIN metalift.user_accounts a ON a.id=:tech AND a.role='TECHNICIAN' AND a.is_active
        JOIN metalift.staff_responsibilities sr ON sr.user_id=a.id
          AND sr.responsibility='MAINTENANCE' AND sr.revoked_at IS NULL
        WHERE s.id=:site AND sw.legacy_review_required=FALSE
        AND sw.service_accepted_at IS NOT NULL AND sw.maintenance_accepted_at IS NOT NULL
        AND s.latitude IS NOT NULL AND s.longitude IS NOT NULL FOR UPDATE OF s,sw"""

SQL_03 = """SELECT id,technician_id FROM metalift.service_schedules
        WHERE site_id=:site AND service_kind='MAINTENANCE' AND status='SCHEDULED' FOR UPDATE"""

SQL_04 = """SELECT schedule_id FROM metalift.service_checkins WHERE schedule_id=:id"""

SQL_05 = """INSERT INTO metalift.service_plans
           (site_id,technician_id,admin_id,interval_days,interval_months)
           VALUES (:site,:tech,:actor,60,2) ON CONFLICT(site_id) DO UPDATE SET
           technician_id=:tech,admin_id=:actor,interval_days=60,interval_months=2"""

SQL_06 = """UPDATE metalift.service_schedules SET technician_id=:tech,
                updated_at=now() WHERE id=:id"""

SQL_07 = """INSERT INTO metalift.service_reminder_outbox
                (schedule_id,recipient_user_id,scheduled_date)
                SELECT :id,:tech,scheduled_date FROM metalift.service_reminder_outbox
                WHERE schedule_id=:id AND recipient_user_id=:technician_id
                AND scheduled_date>=timezone('Asia/Ho_Chi_Minh',now())::date
                ON CONFLICT(schedule_id,recipient_user_id,scheduled_date) DO UPDATE
                SET status='PENDING',sent_at=NULL"""
