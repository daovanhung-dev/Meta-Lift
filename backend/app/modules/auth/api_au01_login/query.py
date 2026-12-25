"""Các câu lệnh SQL phục vụ đăng nhập."""

FIND_ACCOUNT = """
SELECT id, display_name, role, password_hash, is_active, first_login_pending
FROM metalift.user_accounts
WHERE lower(username) = :identifier OR (phone = :identifier AND NOT first_login_pending)
FOR UPDATE
"""

LOCK_ATTEMPT = """
INSERT INTO metalift.login_attempts (bucket, expires_at)
VALUES (:bucket, clock_timestamp() + make_interval(secs => :window_seconds))
ON CONFLICT (bucket) DO UPDATE SET
    failures = CASE WHEN login_attempts.expires_at <= clock_timestamp()
        THEN 0 ELSE login_attempts.failures END,
    expires_at = CASE WHEN login_attempts.expires_at <= clock_timestamp()
        THEN clock_timestamp() + make_interval(secs => :window_seconds)
        ELSE login_attempts.expires_at END
RETURNING failures, ceil(extract(epoch FROM expires_at - clock_timestamp())) AS retry_after
"""

RECORD_FAILURE = """
UPDATE metalift.login_attempts SET failures = failures + 1
WHERE bucket = :bucket
"""

CLEAR_ATTEMPT = """
DELETE FROM metalift.login_attempts WHERE bucket = :bucket
"""

RECORD_LOGIN = """
UPDATE metalift.user_accounts
SET last_login_at = now(), updated_at = now(), password_hash = :password_hash
WHERE id = :id
"""

CREATE_REFRESH_TOKEN = """
INSERT INTO metalift.auth_refresh_tokens (token_hash, session_id, user_id, expires_at)
VALUES (
    :token_hash,
    :session_id,
    :user_id,
    clock_timestamp() + make_interval(days => :expires_in_days)
)
"""

DELETE_EXPIRED_REFRESH_TOKENS = """
DELETE FROM metalift.auth_refresh_tokens
WHERE expires_at <= clock_timestamp()
"""

CREATE_ACCOUNT = """
INSERT INTO metalift.user_accounts
    (username, phone, display_name, role, password_hash, is_active, admin_scope)
VALUES (:username, :phone, :display_name, :role, :password_hash, TRUE, :admin_scope)
RETURNING id
"""
