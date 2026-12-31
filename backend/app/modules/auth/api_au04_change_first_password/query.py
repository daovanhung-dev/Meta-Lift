"""Các câu SQL của API đổi mật khẩu đầu tiên."""

SQL_01 = """SELECT id FROM metalift.user_accounts
        WHERE id=:id AND role='CUSTOMER' AND first_login_pending AND is_active FOR UPDATE"""

SQL_02 = """UPDATE metalift.user_accounts SET password_hash=:password,
        first_login_pending=false, updated_at=now() WHERE id=:id"""

SQL_03 = """UPDATE metalift.auth_refresh_tokens SET revoked_at=now()
        WHERE user_id=:id AND revoked_at IS NULL"""

SQL_04 = """INSERT INTO metalift.audit_events
        (actor_id,actor_role,action,entity_type,entity_id)
        VALUES (:id,'CUSTOMER','FIRST_PASSWORD_CHANGED','USER_ACCOUNT',:id)"""
