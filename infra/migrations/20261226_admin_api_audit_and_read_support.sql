BEGIN;

ALTER TABLE metalift.audit_events
    ADD COLUMN IF NOT EXISTS changes JSONB NOT NULL DEFAULT '{}'::jsonb;

DO $$
BEGIN
    IF NOT EXISTS (
        SELECT 1 FROM pg_constraint
        WHERE conname = 'ck_audit_events_changes_object'
          AND conrelid = 'metalift.audit_events'::regclass
    ) THEN
        ALTER TABLE metalift.audit_events
            ADD CONSTRAINT ck_audit_events_changes_object
            CHECK (jsonb_typeof(changes) = 'object');
    END IF;
END;
$$;

CREATE INDEX IF NOT EXISTS ix_user_accounts_role_active_created_at
    ON metalift.user_accounts (role, is_active, created_at DESC, id DESC);

CREATE INDEX IF NOT EXISTS ix_audit_events_occurred_at_id
    ON metalift.audit_events (occurred_at DESC, id DESC);

DO $$
BEGIN
    IF EXISTS (SELECT 1 FROM pg_roles WHERE rolname = 'metalift_app') THEN
        EXECUTE 'GRANT SELECT ON metalift.audit_events TO metalift_app';
    END IF;
END;
$$;

COMMIT;
