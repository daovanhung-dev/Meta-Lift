"""Các câu lệnh SQL phục vụ đăng nhập."""

FIND_ACCOUNT = """
SELECT id, display_name, role, password_hash, is_active
FROM metalift.user_accounts
WHERE lower(username) = :identifier OR phone = :identifier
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

CREATE_ACCOUNT = """
INSERT INTO metalift.user_accounts
    (username, phone, display_name, role, password_hash, is_active)
VALUES (:username, :phone, :display_name, :role, :password_hash, TRUE)
RETURNING id
"""
