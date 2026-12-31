"""Các câu SQL dùng chung trong nghiệp vụ kỹ thuật."""

ACTIVE_ASSIGNMENT_1 = """SELECT id FROM metalift.technical_assignments
           WHERE project_id = :project_id AND technician_id = :technician_id
             AND status = 'ACTIVE' FOR UPDATE"""

AUDIT_ENGINEER_1 = """INSERT INTO metalift.audit_events
           (actor_id, actor_role, action, entity_type, entity_id)
           VALUES (:actor_id, 'TECHNICIAN', :action, :entity_type, :entity_id)"""

ENQUEUE_VISIT_REMINDERS_1 = """
INSERT INTO metalift.reminder_series (schedule_id) VALUES (:schedule_id) RETURNING id"""

ENQUEUE_VISIT_REMINDERS_2 = """INSERT INTO metalift.reminder_outbox
                   (series_id, recipient_user_id, scheduled_date)
                   VALUES (:series_id, :recipient_id, :scheduled_date)
                   ON CONFLICT (series_id, recipient_user_id, scheduled_date) DO NOTHING"""
