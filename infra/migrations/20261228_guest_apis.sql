-- Lưu challenge đăng ký Customer, SMS outbox mã hóa và thông báo in-app Guest.
BEGIN;

ALTER TABLE metalift.projects
    ADD COLUMN IF NOT EXISTS updated_at TIMESTAMPTZ NOT NULL DEFAULT clock_timestamp();

CREATE OR REPLACE FUNCTION metalift.touch_project_updated_at()
RETURNS TRIGGER
LANGUAGE plpgsql
AS $$
BEGIN
    NEW.updated_at := clock_timestamp();
    RETURN NEW;
END;
$$;

DROP TRIGGER IF EXISTS trg_projects_updated_at ON metalift.projects;
CREATE TRIGGER trg_projects_updated_at
    BEFORE UPDATE ON metalift.projects
    FOR EACH ROW
    EXECUTE FUNCTION metalift.touch_project_updated_at();

CREATE TABLE IF NOT EXISTS metalift.guest_registration_challenges (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    full_name VARCHAR(120) NOT NULL CHECK (length(btrim(full_name)) BETWEEN 1 AND 120),
    phone VARCHAR(16) NOT NULL CHECK (phone ~ '^[+][1-9][0-9]{7,14}$'),
    password_hash TEXT NOT NULL CHECK (password_hash LIKE '$argon2id$%'),
    code_hash CHAR(64) NOT NULL CHECK (code_hash ~ '^[0-9a-f]{64}$'),
    status VARCHAR(24) NOT NULL DEFAULT 'PENDING_VERIFICATION'
        CHECK (status IN ('PENDING_VERIFICATION', 'VERIFIED', 'EXPIRED', 'LOCKED')),
    attempt_count SMALLINT NOT NULL DEFAULT 0 CHECK (attempt_count BETWEEN 0 AND 5),
    resend_count SMALLINT NOT NULL DEFAULT 0 CHECK (resend_count BETWEEN 0 AND 5),
    code_expires_at TIMESTAMPTZ NOT NULL,
    expires_at TIMESTAMPTZ NOT NULL,
    last_code_sent_at TIMESTAMPTZ NOT NULL DEFAULT clock_timestamp(),
    verified_at TIMESTAMPTZ,
    created_at TIMESTAMPTZ NOT NULL DEFAULT clock_timestamp(),
    updated_at TIMESTAMPTZ NOT NULL DEFAULT clock_timestamp(),
    CONSTRAINT ck_guest_registration_expiry CHECK (expires_at > created_at),
    CONSTRAINT ck_guest_registration_code_expiry CHECK (code_expires_at <= expires_at),
    CONSTRAINT ck_guest_registration_verified CHECK (
        (status = 'VERIFIED' AND verified_at IS NOT NULL)
        OR (status <> 'VERIFIED' AND verified_at IS NULL)
    )
);

CREATE UNIQUE INDEX IF NOT EXISTS ux_guest_registration_active_phone
    ON metalift.guest_registration_challenges (phone)
    WHERE status = 'PENDING_VERIFICATION';
CREATE INDEX IF NOT EXISTS ix_guest_registration_expiry
    ON metalift.guest_registration_challenges (expires_at, status);

CREATE TABLE IF NOT EXISTS metalift.guest_sms_outbox (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    challenge_id UUID NOT NULL REFERENCES metalift.guest_registration_challenges(id)
        ON DELETE CASCADE,
    phone_hash CHAR(64) NOT NULL CHECK (phone_hash ~ '^[0-9a-f]{64}$'),
    message_kind VARCHAR(16) NOT NULL CHECK (message_kind IN ('REGISTRATION', 'RESEND')),
    payload_nonce BYTEA NOT NULL CHECK (octet_length(payload_nonce) = 12),
    payload_ciphertext BYTEA NOT NULL CHECK (octet_length(payload_ciphertext) >= 16),
    status VARCHAR(16) NOT NULL DEFAULT 'PENDING'
        CHECK (status IN ('PENDING', 'SENT', 'FAILED', 'SUPERSEDED')),
    failure_code VARCHAR(64),
    sent_at TIMESTAMPTZ,
    created_at TIMESTAMPTZ NOT NULL DEFAULT clock_timestamp(),
    CONSTRAINT ck_guest_sms_outbox_sent CHECK (
        (status = 'SENT' AND sent_at IS NOT NULL)
        OR (status <> 'SENT' AND sent_at IS NULL)
    )
);
CREATE INDEX IF NOT EXISTS ix_guest_sms_outbox_phone_kind_created
    ON metalift.guest_sms_outbox (phone_hash, message_kind, created_at DESC);
CREATE INDEX IF NOT EXISTS ix_guest_sms_outbox_pending
    ON metalift.guest_sms_outbox (created_at, id) WHERE status = 'PENDING';

CREATE TABLE IF NOT EXISTS metalift.guest_registration_idempotency (
    operation VARCHAR(64) NOT NULL,
    key_hash CHAR(64) NOT NULL CHECK (key_hash ~ '^[0-9a-f]{64}$'),
    request_hash CHAR(64) NOT NULL CHECK (request_hash ~ '^[0-9a-f]{64}$'),
    challenge_id UUID REFERENCES metalift.guest_registration_challenges(id) ON DELETE SET NULL,
    response_status SMALLINT,
    response_body JSONB,
    created_at TIMESTAMPTZ NOT NULL DEFAULT clock_timestamp(),
    expires_at TIMESTAMPTZ NOT NULL,
    PRIMARY KEY (operation, key_hash),
    CONSTRAINT ck_guest_registration_idempotency_response CHECK (
        (response_status IS NULL AND response_body IS NULL)
        OR (response_status BETWEEN 200 AND 599 AND response_body IS NOT NULL)
    ),
    CONSTRAINT ck_guest_registration_idempotency_expiry CHECK (expires_at > created_at)
);
CREATE INDEX IF NOT EXISTS ix_guest_registration_idempotency_expiry
    ON metalift.guest_registration_idempotency (expires_at);

CREATE TABLE IF NOT EXISTS metalift.guest_notifications (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    recipient_user_id UUID NOT NULL REFERENCES metalift.user_accounts(id) ON DELETE CASCADE,
    kind VARCHAR(64) NOT NULL CHECK (kind IN ('INITIAL_SURVEY_SCHEDULED')),
    message TEXT NOT NULL CHECK (length(btrim(message)) > 0),
    created_at TIMESTAMPTZ NOT NULL DEFAULT clock_timestamp(),
    sent_at TIMESTAMPTZ,
    read_at TIMESTAMPTZ,
    reference_type VARCHAR(32) NOT NULL CHECK (reference_type IN ('PROJECT', 'VISIT_SCHEDULE')),
    reference_id UUID NOT NULL,
    UNIQUE (recipient_user_id, kind, reference_type, reference_id)
);
CREATE INDEX IF NOT EXISTS ix_guest_notifications_recipient_created
    ON metalift.guest_notifications (recipient_user_id, created_at DESC, id DESC);
CREATE INDEX IF NOT EXISTS ix_guest_notifications_unread
    ON metalift.guest_notifications (recipient_user_id, created_at DESC, id DESC)
    WHERE read_at IS NULL;

DO $$
BEGIN
    IF EXISTS (SELECT 1 FROM pg_roles WHERE rolname = 'metalift_app') THEN
        EXECUTE 'GRANT SELECT, INSERT, UPDATE ON metalift.guest_registration_challenges TO metalift_app';
        EXECUTE 'GRANT SELECT, INSERT, UPDATE ON metalift.guest_sms_outbox TO metalift_app';
        EXECUTE 'GRANT SELECT, INSERT, UPDATE, DELETE ON metalift.guest_registration_idempotency TO metalift_app';
        EXECUTE 'GRANT SELECT, INSERT, UPDATE ON metalift.guest_notifications TO metalift_app';
    END IF;
END;
$$;

COMMIT;
