BEGIN;

CREATE TABLE IF NOT EXISTS metalift.service_feedback (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    service_schedule_id UUID NOT NULL REFERENCES metalift.service_schedules(id),
    project_id UUID NOT NULL REFERENCES metalift.projects(id),
    technician_id UUID NOT NULL REFERENCES metalift.user_accounts(id),
    customer_id UUID NOT NULL REFERENCES metalift.user_accounts(id),
    customer_display_name VARCHAR(255) NOT NULL,
    rating SMALLINT NOT NULL CHECK (rating BETWEEN 1 AND 5),
    comment TEXT,
    submitted_at TIMESTAMPTZ NOT NULL DEFAULT clock_timestamp(),
    CONSTRAINT uq_service_feedback_schedule_customer UNIQUE (service_schedule_id, customer_id)
);

CREATE INDEX IF NOT EXISTS ix_service_feedback_project_submitted_at
    ON metalift.service_feedback (project_id, submitted_at DESC);

CREATE INDEX IF NOT EXISTS ix_service_feedback_technician_submitted_at
    ON metalift.service_feedback (technician_id, submitted_at DESC);

DO $$
BEGIN
    IF EXISTS (SELECT 1 FROM pg_roles WHERE rolname = 'metalift_app') THEN
        GRANT SELECT, INSERT ON metalift.service_feedback TO metalift_app;
    END IF;
END $$;

COMMIT;

