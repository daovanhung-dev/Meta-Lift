"""Các câu SQL của API bảo trì."""

SQL_01 = """SELECT user_id FROM metalift.staff_responsibilities
           WHERE user_id=:actor AND responsibility='MAINTENANCE' AND revoked_at IS NULL"""

SQL_02 = """SELECT site_id,scheduled_at,technician_id FROM metalift.service_schedules
           WHERE id=:id AND technician_id=:actor AND service_kind='MAINTENANCE'
             AND status='SCHEDULED' FOR UPDATE"""

SQL_03 = """SELECT schedule_id FROM metalift.service_checkins WHERE schedule_id=:id"""

SQL_04 = """INSERT INTO metalift.service_schedule_change_history
           (schedule_id,previous_date,new_date,reason,changed_by)
           VALUES (:id,:previous,:next,:reason,:actor)"""

SQL_05 = """UPDATE metalift.service_schedules SET scheduled_at=:next,updated_at=clock_timestamp()
           WHERE id=:id"""

SQL_06 = """INSERT INTO metalift.service_schedule_events
           (schedule_id,actor_id,previous_status,new_status,reason)
           VALUES (:id,:actor,'SCHEDULED','SCHEDULED',:reason)"""
