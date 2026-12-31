"""Các câu SQL của API quy trình kỹ thuật."""

SELECT_USER_ACCOUNTS_01 = """
SELECT role,is_active FROM metalift.user_accounts WHERE id=:user FOR UPDATE"""

INSERT_STAFF_RESPONSIBILITIES_02 = """
INSERT INTO metalift.staff_responsibilities(user_id,responsibility,granted_by)
           VALUES (:user,:responsibility,:actor)
           ON CONFLICT (user_id,responsibility) DO UPDATE
           SET granted_by=:actor,granted_at=clock_timestamp(),revoked_at=NULL,revoked_by=NULL"""

INSERT_STAFF_RESPONSIBILITY_EVENTS_03 = """INSERT INTO metalift.staff_responsibility_events
           (user_id,responsibility,action,actor_id)
           VALUES (:user,:responsibility,'GRANTED',:actor)"""
