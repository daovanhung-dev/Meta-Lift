"""SQL statements used by refresh-token rotation."""

FIND_REFRESH_TOKEN = """
SELECT
    token.session_id,
    token.user_id,
    token.expires_at,
    token.consumed_at,
    token.revoked_at,
    account.is_active AND NOT account.first_login_pending AS is_active,
    account.role,
    token.expires_at <= clock_timestamp() AS is_expired
FROM metalift.auth_refresh_tokens AS token
JOIN metalift.user_accounts AS account ON account.id = token.user_id
WHERE token.token_hash = :token_hash
FOR UPDATE OF token, account
"""

FIND_REFRESH_TOKEN_FOR_LOGOUT = """
SELECT session_id
FROM metalift.auth_refresh_tokens
WHERE token_hash = :token_hash AND revoked_at IS NULL
FOR UPDATE
"""

CONSUME_REFRESH_TOKEN = """
UPDATE metalift.auth_refresh_tokens
SET consumed_at = clock_timestamp()
WHERE token_hash = :token_hash
"""

EXTEND_SESSION_EXPIRY = """
WITH next_expiry AS (
    SELECT clock_timestamp() + make_interval(days => :expires_in_days) AS expires_at
)
UPDATE metalift.auth_refresh_tokens
SET expires_at = (SELECT expires_at FROM next_expiry)
WHERE session_id = :session_id
RETURNING expires_at
"""

REVOKE_SESSION = """
UPDATE metalift.auth_refresh_tokens
SET revoked_at = clock_timestamp()
WHERE session_id = :session_id AND revoked_at IS NULL
"""

CREATE_REFRESH_TOKEN = """
INSERT INTO metalift.auth_refresh_tokens (token_hash, session_id, user_id, expires_at)
VALUES (
    :token_hash,
    :session_id,
    :user_id,
    :expires_at
)
"""
