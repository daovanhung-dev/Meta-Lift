BEGIN;

ALTER TABLE metalift.site_workflow_events
    DROP CONSTRAINT IF EXISTS site_workflow_events_event_type_check;
ALTER TABLE metalift.site_workflow_events
    ADD CONSTRAINT site_workflow_events_event_type_check CHECK (event_type IN (
        'WORKFLOW_CREATED', 'LEGACY_RECONCILED', 'FORM_SUBMITTED', 'FORM_DECIDED',
        'STEP_COMPLETED', 'STEP_SKIPPED', 'STEP_REOPENED', 'TECHNICIAN_ASSIGNED',
        'TECHNICIAN_REPLACED', 'NOTICE_RECORDED', 'ISSUE_OPENED', 'ISSUE_UPDATED',
        'PRODUCTION_APPROVED', 'PAYMENT_RECORDED', 'PAYMENT_CONFIRMED',
        'DELIVERY_RECORDED', 'TASK_CREATED', 'TASK_SENT'
    ));

CREATE TABLE IF NOT EXISTS metalift.site_workflow_tasks (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    site_id UUID NOT NULL REFERENCES metalift.site_workflows(site_id) ON DELETE CASCADE,
    task_type VARCHAR(24) NOT NULL
        CHECK (task_type IN ('PAYMENT_REQUEST', 'PRODUCTION_ORDER')),
    step_number SMALLINT NOT NULL CHECK (step_number IN (6, 9, 14)),
    installment VARCHAR(16) CHECK (
        installment IS NULL OR installment IN ('PRODUCTION', 'DELIVERY', 'HANDOVER')
    ),
    assigned_to UUID NOT NULL REFERENCES metalift.user_accounts(id),
    created_by UUID NOT NULL REFERENCES metalift.user_accounts(id),
    instructions TEXT NOT NULL CHECK (length(btrim(instructions)) > 0),
    status VARCHAR(16) NOT NULL DEFAULT 'ASSIGNED'
        CHECK (status IN ('ASSIGNED', 'SENT', 'CANCELLED')),
    sent_by UUID REFERENCES metalift.user_accounts(id),
    sent_at TIMESTAMPTZ,
    external_reference TEXT,
    evidence_refs JSONB NOT NULL DEFAULT '[]'::jsonb
        CHECK (jsonb_typeof(evidence_refs) = 'array'),
    created_at TIMESTAMPTZ NOT NULL DEFAULT clock_timestamp(),
    updated_at TIMESTAMPTZ NOT NULL DEFAULT clock_timestamp(),
    CHECK ((status = 'SENT') = (sent_by IS NOT NULL AND sent_at IS NOT NULL)),
    CHECK ((task_type = 'PAYMENT_REQUEST' AND installment IS NOT NULL)
        OR (task_type = 'PRODUCTION_ORDER' AND installment IS NULL))
);
CREATE INDEX IF NOT EXISTS ix_site_workflow_tasks_site_step
    ON metalift.site_workflow_tasks(site_id, step_number, created_at DESC);
CREATE INDEX IF NOT EXISTS ix_site_workflow_tasks_assignee
    ON metalift.site_workflow_tasks(assigned_to, status, created_at DESC);

DO $$
BEGIN
    IF EXISTS (SELECT 1 FROM pg_roles WHERE rolname = 'metalift_app') THEN
        GRANT SELECT, INSERT, UPDATE ON metalift.site_workflow_tasks TO metalift_app;
    END IF;
END;
$$;

COMMIT;
