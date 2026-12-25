-- Bổ sung audit và idempotency cho API Admin tạo nhân viên.
-- Migration chỉ thêm bảng/index và quyền, không xóa hoặc đổi dữ liệu hiện có.
BEGIN;

CREATE TABLE IF NOT EXISTS metalift.api_idempotency (
    actor_id UUID NOT NULL
        REFERENCES metalift.user_accounts(id) ON DELETE CASCADE,
    operation VARCHAR(100) NOT NULL,
    idempotency_key VARCHAR(128) NOT NULL,
    request_hash CHAR(64) NOT NULL,
    response_status SMALLINT,
    response_data JSONB,
    created_at TIMESTAMPTZ NOT NULL DEFAULT clock_timestamp(),
    expires_at TIMESTAMPTZ NOT NULL,
    PRIMARY KEY (actor_id, operation, idempotency_key),
    CONSTRAINT ck_api_idempotency_hash
        CHECK (request_hash ~ '^[0-9a-f]{64}$'),
    CONSTRAINT ck_api_idempotency_response
        CHECK (
            (response_status IS NULL AND response_data IS NULL)
            OR (
                response_status IS NOT NULL
                AND response_status BETWEEN 200 AND 599
                AND response_data IS NOT NULL
            )
        ),
    CONSTRAINT ck_api_idempotency_expiry
        CHECK (expires_at > created_at)
);

CREATE INDEX IF NOT EXISTS ix_api_idempotency_actor_expires_at
    ON metalift.api_idempotency (actor_id, expires_at);

CREATE TABLE IF NOT EXISTS metalift.audit_events (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    actor_id UUID NOT NULL,
    actor_role VARCHAR(32) NOT NULL,
    action VARCHAR(100) NOT NULL,
    entity_type VARCHAR(100) NOT NULL,
    entity_id UUID NOT NULL,
    occurred_at TIMESTAMPTZ NOT NULL DEFAULT clock_timestamp(),
    reason TEXT
);

CREATE INDEX IF NOT EXISTS ix_audit_events_actor_occurred_at
    ON metalift.audit_events (actor_id, occurred_at DESC);

CREATE INDEX IF NOT EXISTS ix_audit_events_entity_occurred_at
    ON metalift.audit_events (entity_type, entity_id, occurred_at DESC);

DO $$
BEGIN
    IF EXISTS (SELECT 1 FROM pg_roles WHERE rolname = 'metalift_app') THEN
        EXECUTE 'GRANT SELECT, INSERT, UPDATE, DELETE ON metalift.api_idempotency TO metalift_app';
        EXECUTE 'GRANT INSERT ON metalift.audit_events TO metalift_app';
    END IF;
END;
$$;

COMMIT;
