-- Lưu hash refresh token và các bản đã xoay để phát hiện token bị dùng lại.
BEGIN;

CREATE TABLE IF NOT EXISTS metalift.auth_refresh_tokens (
    token_hash TEXT PRIMARY KEY,
    session_id UUID NOT NULL,
    user_id UUID NOT NULL
        REFERENCES metalift.user_accounts(id) ON DELETE CASCADE,
    issued_at TIMESTAMPTZ NOT NULL DEFAULT clock_timestamp(),
    expires_at TIMESTAMPTZ NOT NULL,
    consumed_at TIMESTAMPTZ,
    revoked_at TIMESTAMPTZ,
    CONSTRAINT ck_auth_refresh_tokens_hash
        CHECK (token_hash ~ '^[0-9a-f]{64}$'),
    CONSTRAINT ck_auth_refresh_tokens_expiry
        CHECK (expires_at > issued_at)
);

CREATE INDEX IF NOT EXISTS ix_auth_refresh_tokens_session_id
    ON metalift.auth_refresh_tokens (session_id);
CREATE INDEX IF NOT EXISTS ix_auth_refresh_tokens_expires_at
    ON metalift.auth_refresh_tokens (expires_at);

COMMIT;
