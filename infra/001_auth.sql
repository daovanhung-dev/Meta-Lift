-- Nâng cấp schema Meta Lift hiện có để hỗ trợ đăng nhập bằng mật khẩu.
BEGIN;

ALTER TABLE metalift.user_accounts
    ADD COLUMN IF NOT EXISTS username VARCHAR(100),
    ADD COLUMN IF NOT EXISTS phone VARCHAR(16),
    ADD COLUMN IF NOT EXISTS password_hash TEXT,
    ADD COLUMN IF NOT EXISTS is_active BOOLEAN NOT NULL DEFAULT FALSE,
    ADD COLUMN IF NOT EXISTS last_login_at TIMESTAMPTZ,
    ADD COLUMN IF NOT EXISTS created_at TIMESTAMPTZ NOT NULL DEFAULT now(),
    ADD COLUMN IF NOT EXISTS updated_at TIMESTAMPTZ NOT NULL DEFAULT now();

CREATE UNIQUE INDEX IF NOT EXISTS ux_user_accounts_username
    ON metalift.user_accounts (lower(username)) WHERE username IS NOT NULL;
CREATE UNIQUE INDEX IF NOT EXISTS ux_user_accounts_phone
    ON metalift.user_accounts (phone) WHERE phone IS NOT NULL;

DO $$
BEGIN
    IF NOT EXISTS (
        SELECT 1 FROM pg_constraint
        WHERE conrelid = 'metalift.user_accounts'::regclass
          AND conname = 'ck_user_accounts_login'
    ) THEN
        ALTER TABLE metalift.user_accounts ADD CONSTRAINT ck_user_accounts_login CHECK (
            (username IS NULL OR username ~ '^[A-Za-z][A-Za-z0-9_.-]{0,99}$')
            AND (phone IS NULL OR phone ~ '^[+][1-9][0-9]{7,14}$')
            AND (password_hash IS NULL OR (
                password_hash LIKE '$argon2id$%'
                AND (username IS NOT NULL OR phone IS NOT NULL)
            ))
            AND (NOT is_active OR password_hash IS NOT NULL)
        );
    END IF;
END $$;

CREATE TABLE IF NOT EXISTS metalift.login_attempts (
    bucket TEXT PRIMARY KEY,
    failures INTEGER NOT NULL DEFAULT 0 CHECK (failures >= 0),
    expires_at TIMESTAMPTZ NOT NULL
);

CREATE INDEX IF NOT EXISTS ix_login_attempts_expires_at
    ON metalift.login_attempts (expires_at);

COMMIT;
