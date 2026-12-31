"""Các câu SQL của API quy trình kỹ thuật."""

UPDATE_STAFF_RESPONSIBILITIES_01 = """UPDATE metalift.staff_responsibilities
           SET revoked_at=clock_timestamp(),revoked_by=:actor
           WHERE user_id=:user AND responsibility=:responsibility AND revoked_at IS NULL
           RETURNING user_id"""

INSERT_STAFF_RESPONSIBILITY_EVENTS_02 = """INSERT INTO metalift.staff_responsibility_events
           (user_id,responsibility,action,actor_id)
           VALUES (:user,:responsibility,'REVOKED',:actor)"""
