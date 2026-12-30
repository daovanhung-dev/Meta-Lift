BEGIN;

ALTER TABLE metalift.commercial_documents
    ADD COLUMN IF NOT EXISTS processing_started_at TIMESTAMPTZ;

UPDATE metalift.commercial_documents
SET processing_started_at = clock_timestamp() - interval '11 minutes'
WHERE status = 'PROCESSING' AND processing_started_at IS NULL;

CREATE INDEX IF NOT EXISTS ix_commercial_documents_recovery
    ON metalift.commercial_documents(processing_started_at)
    WHERE status = 'PROCESSING';

DO $$
BEGIN
    IF EXISTS (SELECT 1 FROM pg_roles WHERE rolname = 'metalift_app') THEN
        GRANT SELECT, UPDATE ON metalift.commercial_documents TO metalift_app;
    END IF;
END;
$$;

COMMIT;
