BEGIN;

ALTER TABLE metalift.media_assets
    DROP CONSTRAINT IF EXISTS media_assets_parent_type_check;
ALTER TABLE metalift.media_assets
    ADD CONSTRAINT media_assets_parent_type_check CHECK (parent_type IN (
        'LEAD', 'LEAD_COMMUNICATION', 'CONTRACT_SIGNING_RECORD', 'PROJECT',
        'TECHNICAL_CONTACT', 'SITE_WORKFLOW'
    ));

ALTER TABLE metalift.contracts
    ADD COLUMN IF NOT EXISTS total_amount BIGINT
        CHECK (total_amount IS NULL OR total_amount > 0);

CREATE TABLE IF NOT EXISTS metalift.staff_responsibilities (
    user_id UUID NOT NULL REFERENCES metalift.user_accounts(id) ON DELETE CASCADE,
    responsibility VARCHAR(32) NOT NULL CHECK (responsibility IN (
        'TECHNICAL_MANAGER', 'ACCOUNTING', 'MATERIALS', 'MAINTENANCE'
    )),
    granted_by UUID NOT NULL REFERENCES metalift.user_accounts(id),
    granted_at TIMESTAMPTZ NOT NULL DEFAULT clock_timestamp(),
    revoked_at TIMESTAMPTZ,
    revoked_by UUID REFERENCES metalift.user_accounts(id),
    PRIMARY KEY (user_id, responsibility),
    CHECK ((revoked_at IS NULL) = (revoked_by IS NULL))
);
CREATE INDEX IF NOT EXISTS ix_staff_responsibilities_active
    ON metalift.staff_responsibilities(responsibility, user_id) WHERE revoked_at IS NULL;

CREATE TABLE IF NOT EXISTS metalift.staff_responsibility_events (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    user_id UUID NOT NULL REFERENCES metalift.user_accounts(id) ON DELETE CASCADE,
    responsibility VARCHAR(32) NOT NULL CHECK (responsibility IN (
        'TECHNICAL_MANAGER', 'ACCOUNTING', 'MATERIALS', 'MAINTENANCE'
    )),
    action VARCHAR(16) NOT NULL CHECK (action IN ('GRANTED', 'REVOKED')),
    actor_id UUID NOT NULL REFERENCES metalift.user_accounts(id),
    occurred_at TIMESTAMPTZ NOT NULL DEFAULT clock_timestamp()
);

CREATE TABLE IF NOT EXISTS metalift.site_workflows (
    site_id UUID PRIMARY KEY REFERENCES metalift.sites(id) ON DELETE CASCADE,
    project_id UUID NOT NULL REFERENCES metalift.projects(id) ON DELETE CASCADE,
    current_step SMALLINT NOT NULL DEFAULT 1 CHECK (current_step BETWEEN 1 AND 16),
    house_type VARCHAR(16) CHECK (house_type IS NULL OR house_type IN ('NEW', 'RENOVATION')),
    elevator_type VARCHAR(16) CHECK (
        elevator_type IS NULL OR elevator_type IN ('GLASS', 'MASONRY')
    ),
    floor_count SMALLINT CHECK (floor_count IS NULL OR floor_count BETWEEN 1 AND 100),
    technician_id UUID REFERENCES metalift.user_accounts(id),
    legacy_review_required BOOLEAN NOT NULL DEFAULT FALSE,
    review_completed_at TIMESTAMPTZ,
    pit_concrete_completed_at TIMESTAMPTZ,
    construction_started_at TIMESTAMPTZ,
    frame_arrived_at TIMESTAMPTZ,
    elevator_arrived_at TIMESTAMPTZ,
    production_approved_at TIMESTAMPTZ,
    production_approved_by UUID REFERENCES metalift.user_accounts(id),
    inspection_passed_at TIMESTAMPTZ,
    handed_over_at TIMESTAMPTZ,
    service_accepted_at TIMESTAMPTZ,
    address_confirmed_at TIMESTAMPTZ,
    address_confirmed_by UUID REFERENCES metalift.user_accounts(id),
    verified_address TEXT,
    planned_measurement_floors SMALLINT[],
    measurement_plan_approved_by UUID REFERENCES metalift.user_accounts(id),
    measurement_plan_approved_at TIMESTAMPTZ,
    maintenance_accepted_at TIMESTAMPTZ,
    maintenance_accepted_by UUID REFERENCES metalift.user_accounts(id),
    created_at TIMESTAMPTZ NOT NULL DEFAULT clock_timestamp(),
    updated_at TIMESTAMPTZ NOT NULL DEFAULT clock_timestamp(),
    FOREIGN KEY (project_id, site_id) REFERENCES metalift.sites(project_id, id),
    CHECK ((production_approved_at IS NULL) = (production_approved_by IS NULL)),
    CHECK ((legacy_review_required AND review_completed_at IS NULL)
        OR NOT legacy_review_required)
);
CREATE INDEX IF NOT EXISTS ix_site_workflows_technician_step
    ON metalift.site_workflows(technician_id, current_step, site_id);

CREATE TABLE IF NOT EXISTS metalift.site_workflow_assignments (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    site_id UUID NOT NULL REFERENCES metalift.sites(id) ON DELETE CASCADE,
    technician_id UUID NOT NULL REFERENCES metalift.user_accounts(id),
    assigned_by UUID NOT NULL REFERENCES metalift.user_accounts(id),
    assigned_at TIMESTAMPTZ NOT NULL DEFAULT clock_timestamp(),
    ended_at TIMESTAMPTZ,
    ended_by UUID REFERENCES metalift.user_accounts(id),
    reason TEXT,
    handover_notes TEXT,
    CHECK ((ended_at IS NULL) = (ended_by IS NULL))
);
CREATE UNIQUE INDEX IF NOT EXISTS ux_site_workflow_assignments_active
    ON metalift.site_workflow_assignments(site_id) WHERE ended_at IS NULL;
CREATE INDEX IF NOT EXISTS ix_site_workflow_assignments_technician
    ON metalift.site_workflow_assignments(technician_id, assigned_at DESC);

CREATE TABLE IF NOT EXISTS metalift.site_workflow_steps (
    site_id UUID NOT NULL REFERENCES metalift.site_workflows(site_id) ON DELETE CASCADE,
    step_number SMALLINT NOT NULL CHECK (step_number BETWEEN 1 AND 16),
    status VARCHAR(24) NOT NULL DEFAULT 'NOT_STARTED' CHECK (
        status IN ('NOT_STARTED', 'IN_PROGRESS', 'WAITING_REPAIR', 'COMPLETED', 'SKIPPED')
    ),
    completed_at TIMESTAMPTZ,
    completed_by UUID REFERENCES metalift.user_accounts(id),
    reason TEXT,
    updated_at TIMESTAMPTZ NOT NULL DEFAULT clock_timestamp(),
    PRIMARY KEY (site_id, step_number),
    CHECK ((status IN ('COMPLETED', 'SKIPPED')) = (completed_at IS NOT NULL)),
    CHECK ((status IN ('COMPLETED', 'SKIPPED')) = (completed_by IS NOT NULL))
);

CREATE TABLE IF NOT EXISTS metalift.site_workflow_forms (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    site_id UUID NOT NULL REFERENCES metalift.site_workflows(site_id) ON DELETE CASCADE,
    form_code VARCHAR(8) NOT NULL CHECK (form_code IN (
        'BM-01', 'BM-02', 'BM-03', 'BM-04', 'BM-05', 'BM-06',
        'BM-07', 'BM-08', 'BM-09', 'BM-10', 'BM-11'
    )),
    sequence_number SMALLINT NOT NULL DEFAULT 1 CHECK (sequence_number BETWEEN 1 AND 1000),
    version SMALLINT NOT NULL DEFAULT 1 CHECK (version > 0),
    status VARCHAR(24) NOT NULL DEFAULT 'DRAFT'
        CHECK (status IN ('DRAFT', 'SUBMITTED', 'APPROVED', 'CHANGES_REQUESTED')),
    payload JSONB NOT NULL DEFAULT '{}'::jsonb CHECK (jsonb_typeof(payload) = 'object'),
    submitted_by UUID REFERENCES metalift.user_accounts(id),
    submitted_at TIMESTAMPTZ,
    decided_by UUID REFERENCES metalift.user_accounts(id),
    decided_at TIMESTAMPTZ,
    decision_reason TEXT,
    updated_at TIMESTAMPTZ NOT NULL DEFAULT clock_timestamp(),
    UNIQUE (site_id, form_code, sequence_number, version),
    CHECK ((status IN ('SUBMITTED', 'APPROVED', 'CHANGES_REQUESTED')) = (submitted_at IS NOT NULL)),
    CHECK ((status IN ('APPROVED', 'CHANGES_REQUESTED')) = (decided_at IS NOT NULL)),
    CHECK ((decided_at IS NULL) = (decided_by IS NULL))
);
CREATE INDEX IF NOT EXISTS ix_site_workflow_forms_status
    ON metalift.site_workflow_forms(site_id, form_code, sequence_number, status);

CREATE TABLE IF NOT EXISTS metalift.site_workflow_events (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    site_id UUID NOT NULL REFERENCES metalift.site_workflows(site_id) ON DELETE CASCADE,
    actor_id UUID NOT NULL REFERENCES metalift.user_accounts(id),
    event_type VARCHAR(48) NOT NULL CHECK (event_type IN (
        'WORKFLOW_CREATED', 'LEGACY_RECONCILED', 'FORM_SUBMITTED', 'FORM_DECIDED',
        'STEP_COMPLETED', 'STEP_SKIPPED', 'STEP_REOPENED', 'TECHNICIAN_ASSIGNED',
        'TECHNICIAN_REPLACED', 'NOTICE_RECORDED', 'ISSUE_OPENED', 'ISSUE_UPDATED',
        'PRODUCTION_APPROVED', 'PAYMENT_RECORDED', 'PAYMENT_CONFIRMED'
    )),
    step_number SMALLINT CHECK (step_number IS NULL OR step_number BETWEEN 1 AND 16),
    entity_id UUID,
    details JSONB NOT NULL DEFAULT '{}'::jsonb CHECK (jsonb_typeof(details) = 'object'),
    occurred_at TIMESTAMPTZ NOT NULL DEFAULT clock_timestamp()
);
CREATE INDEX IF NOT EXISTS ix_site_workflow_events_site_time
    ON metalift.site_workflow_events(site_id, occurred_at DESC);
ALTER TABLE metalift.site_workflow_events
    DROP CONSTRAINT IF EXISTS site_workflow_events_event_type_check;
ALTER TABLE metalift.site_workflow_events
    ADD CONSTRAINT site_workflow_events_event_type_check CHECK (event_type IN (
        'WORKFLOW_CREATED', 'LEGACY_RECONCILED', 'FORM_SUBMITTED', 'FORM_DECIDED',
        'STEP_COMPLETED', 'STEP_SKIPPED', 'STEP_REOPENED', 'TECHNICIAN_ASSIGNED',
        'TECHNICIAN_REPLACED', 'NOTICE_RECORDED', 'ISSUE_OPENED', 'ISSUE_UPDATED',
        'PRODUCTION_APPROVED', 'PAYMENT_RECORDED', 'PAYMENT_CONFIRMED', 'DELIVERY_RECORDED'
    ));

CREATE TABLE IF NOT EXISTS metalift.site_workflow_deliveries (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    site_id UUID NOT NULL REFERENCES metalift.site_workflows(site_id) ON DELETE CASCADE,
    delivery_type VARCHAR(16) NOT NULL CHECK (delivery_type IN ('FRAME', 'ELEVATOR', 'GLASS')),
    sequence_number SMALLINT NOT NULL DEFAULT 1 CHECK (sequence_number BETWEEN 1 AND 100),
    arrived_at TIMESTAMPTZ NOT NULL,
    recorded_by UUID NOT NULL REFERENCES metalift.user_accounts(id),
    evidence_refs JSONB NOT NULL DEFAULT '[]'::jsonb
        CHECK (jsonb_typeof(evidence_refs) = 'array'),
    created_at TIMESTAMPTZ NOT NULL DEFAULT clock_timestamp(),
    UNIQUE (site_id, delivery_type, sequence_number)
);

CREATE TABLE IF NOT EXISTS metalift.site_workflow_evidence (
    media_ref TEXT PRIMARY KEY REFERENCES metalift.media_assets(media_ref) ON DELETE CASCADE,
    site_id UUID NOT NULL REFERENCES metalift.site_workflows(site_id) ON DELETE CASCADE,
    evidence_type VARCHAR(16) NOT NULL CHECK (
        evidence_type IN ('DRAWING', 'PHOTO', 'SIGNATURE', 'ZALO', 'DOCUMENT')
    ),
    uploaded_by UUID NOT NULL REFERENCES metalift.user_accounts(id),
    uploaded_at TIMESTAMPTZ NOT NULL DEFAULT clock_timestamp()
);
CREATE INDEX IF NOT EXISTS ix_site_workflow_evidence_site_time
    ON metalift.site_workflow_evidence(site_id, uploaded_at DESC);

CREATE TABLE IF NOT EXISTS metalift.site_workflow_legacy_snapshots (
    site_id UUID PRIMARY KEY REFERENCES metalift.site_workflows(site_id) ON DELETE CASCADE,
    source_snapshot JSONB NOT NULL CHECK (jsonb_typeof(source_snapshot) = 'object'),
    captured_at TIMESTAMPTZ NOT NULL DEFAULT clock_timestamp()
);

CREATE TABLE IF NOT EXISTS metalift.service_schedule_change_history (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    schedule_id UUID NOT NULL REFERENCES metalift.service_schedules(id),
    previous_date DATE NOT NULL,
    new_date DATE NOT NULL,
    reason TEXT NOT NULL CHECK (length(btrim(reason)) > 0),
    changed_by UUID NOT NULL REFERENCES metalift.user_accounts(id),
    changed_at TIMESTAMPTZ NOT NULL DEFAULT clock_timestamp()
);
CREATE INDEX IF NOT EXISTS ix_service_schedule_change_history_schedule_time
    ON metalift.service_schedule_change_history(schedule_id, changed_at DESC);

CREATE TABLE IF NOT EXISTS metalift.site_workflow_notices (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    site_id UUID NOT NULL REFERENCES metalift.site_workflows(site_id) ON DELETE CASCADE,
    step_number SMALLINT NOT NULL CHECK (step_number BETWEEN 1 AND 16),
    sequence_number SMALLINT NOT NULL DEFAULT 1 CHECK (sequence_number BETWEEN 1 AND 100),
    recipient_group VARCHAR(16) NOT NULL CHECK (recipient_group IN ('COMPANY', 'CUSTOMER')),
    channel VARCHAR(16) NOT NULL DEFAULT 'ZALO' CHECK (channel = 'ZALO'),
    message TEXT NOT NULL CHECK (length(btrim(message)) > 0),
    sent_at TIMESTAMPTZ NOT NULL,
    sent_by UUID NOT NULL REFERENCES metalift.user_accounts(id),
    evidence_refs JSONB NOT NULL DEFAULT '[]'::jsonb
        CHECK (jsonb_typeof(evidence_refs) = 'array'),
    created_at TIMESTAMPTZ NOT NULL DEFAULT clock_timestamp()
);
CREATE INDEX IF NOT EXISTS ix_site_workflow_notices_site_time
    ON metalift.site_workflow_notices(site_id, sent_at DESC);

CREATE TABLE IF NOT EXISTS metalift.site_workflow_issues (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    site_id UUID NOT NULL REFERENCES metalift.site_workflows(site_id) ON DELETE CASCADE,
    reported_by UUID NOT NULL REFERENCES metalift.user_accounts(id),
    step_number SMALLINT NOT NULL DEFAULT 1 CHECK (step_number BETWEEN 1 AND 16),
    sequence_number SMALLINT NOT NULL DEFAULT 1 CHECK (sequence_number BETWEEN 1 AND 100),
    summary TEXT NOT NULL CHECK (length(btrim(summary)) > 0),
    resolution_owner TEXT NOT NULL CHECK (length(btrim(resolution_owner)) > 0),
    due_date DATE NOT NULL,
    estimated_cost BIGINT CHECK (estimated_cost IS NULL OR estimated_cost >= 0),
    actual_cost BIGINT CHECK (actual_cost IS NULL OR actual_cost >= 0),
    gap_millimeters NUMERIC(8, 2) CHECK (gap_millimeters IS NULL OR gap_millimeters >= 0),
    evidence_refs JSONB NOT NULL DEFAULT '[]'::jsonb
        CHECK (jsonb_typeof(evidence_refs) = 'array'),
    gap_responsibility VARCHAR(16) CHECK (
        gap_responsibility IS NULL OR gap_responsibility IN ('HOMEOWNER', 'COMPANY')
    ),
    gap_decided_by UUID REFERENCES metalift.user_accounts(id),
    gap_decision_reason TEXT,
    status VARCHAR(16) NOT NULL DEFAULT 'OPEN'
        CHECK (status IN ('OPEN', 'IN_PROGRESS', 'DONE', 'CANCELLED')),
    completed_at TIMESTAMPTZ,
    created_at TIMESTAMPTZ NOT NULL DEFAULT clock_timestamp(),
    updated_at TIMESTAMPTZ NOT NULL DEFAULT clock_timestamp(),
    CHECK ((status = 'DONE') = (completed_at IS NOT NULL)),
    CHECK ((gap_responsibility IS NULL) = (gap_decided_by IS NULL))
);
CREATE INDEX IF NOT EXISTS ix_site_workflow_issues_open
    ON metalift.site_workflow_issues(site_id, due_date) WHERE status IN ('OPEN', 'IN_PROGRESS');

CREATE TABLE IF NOT EXISTS metalift.contract_payment_receipts (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    idempotency_key VARCHAR(128) NOT NULL UNIQUE,
    contract_id UUID NOT NULL REFERENCES metalift.contracts(id),
    installment VARCHAR(16) NOT NULL
        CHECK (installment IN ('DEPOSIT', 'PRODUCTION', 'DELIVERY', 'HANDOVER')),
    amount BIGINT NOT NULL CHECK (amount > 0),
    payment_reference VARCHAR(128),
    evidence_refs JSONB NOT NULL DEFAULT '[]'::jsonb
        CHECK (jsonb_typeof(evidence_refs) = 'array'),
    received_at TIMESTAMPTZ NOT NULL,
    recorded_by UUID NOT NULL REFERENCES metalift.user_accounts(id),
    confirmed_at TIMESTAMPTZ,
    confirmed_by UUID REFERENCES metalift.user_accounts(id),
    created_at TIMESTAMPTZ NOT NULL DEFAULT clock_timestamp(),
    CHECK ((confirmed_at IS NULL) = (confirmed_by IS NULL))
);
CREATE INDEX IF NOT EXISTS ix_contract_payment_receipts_contract
    ON metalift.contract_payment_receipts(contract_id, installment, received_at);

CREATE TABLE IF NOT EXISTS metalift.service_maintenance_templates (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    elevator_type VARCHAR(16) NOT NULL CHECK (elevator_type IN ('GLASS', 'MASONRY')),
    version SMALLINT NOT NULL CHECK (version > 0),
    items JSONB NOT NULL CHECK (
        jsonb_typeof(items) = 'array' AND jsonb_array_length(items) BETWEEN 1 AND 10
    ),
    status VARCHAR(16) NOT NULL DEFAULT 'DRAFT'
        CHECK (status IN ('DRAFT', 'ACTIVE', 'RETIRED')),
    created_by UUID NOT NULL REFERENCES metalift.user_accounts(id),
    approved_by UUID REFERENCES metalift.user_accounts(id),
    approved_at TIMESTAMPTZ,
    created_at TIMESTAMPTZ NOT NULL DEFAULT clock_timestamp(),
    UNIQUE (elevator_type, version),
    CHECK (status <> 'ACTIVE' OR (approved_at IS NOT NULL AND approved_by IS NOT NULL)),
    CHECK ((approved_at IS NULL) = (approved_by IS NULL))
);

ALTER TABLE metalift.service_plans
    ADD COLUMN IF NOT EXISTS interval_months SMALLINT NOT NULL DEFAULT 2
        CHECK (interval_months BETWEEN 1 AND 12);
ALTER TABLE metalift.service_records
    ADD COLUMN IF NOT EXISTS template_id UUID REFERENCES metalift.service_maintenance_templates(id),
    ADD COLUMN IF NOT EXISTS homeowner_name TEXT,
    ADD COLUMN IF NOT EXISTS homeowner_signature_ref TEXT,
    ADD COLUMN IF NOT EXISTS technician_signature_ref TEXT,
    ADD COLUMN IF NOT EXISTS photos JSONB NOT NULL DEFAULT '[]'::jsonb
        CHECK (jsonb_typeof(photos) = 'array'),
    ADD COLUMN IF NOT EXISTS next_scheduled_at DATE;

CREATE OR REPLACE FUNCTION metalift.initialize_site_workflow()
RETURNS TRIGGER
LANGUAGE plpgsql
AS $$
BEGIN
    INSERT INTO metalift.site_workflows(site_id, project_id, floor_count)
    VALUES (NEW.id, NEW.project_id, NEW.floor_count)
    ON CONFLICT (site_id) DO NOTHING;
    INSERT INTO metalift.site_workflow_steps(site_id, step_number)
    SELECT NEW.id, n FROM generate_series(1, 16) AS n
    ON CONFLICT (site_id, step_number) DO NOTHING;
    RETURN NEW;
END;
$$;

INSERT INTO metalift.site_workflows(site_id, project_id, floor_count, legacy_review_required)
SELECT s.id, s.project_id, s.floor_count, TRUE FROM metalift.sites s
ON CONFLICT (site_id) DO NOTHING;
INSERT INTO metalift.site_workflow_steps(site_id, step_number)
SELECT s.id, n FROM metalift.sites s CROSS JOIN generate_series(1, 16) AS n
ON CONFLICT (site_id, step_number) DO NOTHING;

INSERT INTO metalift.site_workflow_legacy_snapshots(site_id, source_snapshot)
SELECT s.id, jsonb_build_object(
    'snapshotVersion', 'QT-KT-01-20261226',
    'project', to_jsonb(p),
    'site', to_jsonb(s),
    'siteVisits', COALESCE((
        SELECT jsonb_agg(to_jsonb(v)) FROM metalift.site_visits v WHERE v.site_id = s.id
    ), '[]'::jsonb),
    'siteConditions', COALESCE((
        SELECT jsonb_agg(to_jsonb(sc)) FROM metalift.site_conditions sc WHERE sc.site_id = s.id
    ), '[]'::jsonb),
    'constructionReports', COALESCE((
        SELECT jsonb_agg(to_jsonb(cr))
        FROM metalift.construction_reports cr WHERE cr.site_id = s.id
    ), '[]'::jsonb),
    'installationPlans', COALESCE((
        SELECT jsonb_agg(to_jsonb(ip))
        FROM metalift.installation_plans ip WHERE ip.project_id = p.id
    ), '[]'::jsonb),
    'installationMilestones', COALESCE((
        SELECT jsonb_agg(to_jsonb(im))
        FROM metalift.installation_milestones im
        JOIN metalift.installation_plans ip ON ip.id = im.plan_id
        WHERE ip.project_id = p.id
    ), '[]'::jsonb),
    'installationProgress', COALESCE((
        SELECT jsonb_agg(to_jsonb(iu))
        FROM metalift.installation_progress_updates iu
        JOIN metalift.installation_plans ip ON ip.id = iu.plan_id
        WHERE ip.project_id = p.id
    ), '[]'::jsonb),
    'serviceSchedules', COALESCE((
        SELECT jsonb_agg(to_jsonb(ss))
        FROM metalift.service_schedules ss WHERE ss.site_id = s.id
    ), '[]'::jsonb)
)
FROM metalift.sites s
JOIN metalift.projects p ON p.id = s.project_id
WHERE EXISTS (
    SELECT 1 FROM metalift.site_workflows w
    WHERE w.site_id = s.id AND w.legacy_review_required
)
ON CONFLICT (site_id) DO NOTHING;

DROP TRIGGER IF EXISTS trg_initialize_site_workflow ON metalift.sites;
CREATE TRIGGER trg_initialize_site_workflow
AFTER INSERT ON metalift.sites
FOR EACH ROW EXECUTE FUNCTION metalift.initialize_site_workflow();

DO $$
BEGIN
    IF EXISTS (SELECT 1 FROM pg_roles WHERE rolname = 'metalift_app') THEN
        GRANT SELECT, INSERT, UPDATE ON metalift.staff_responsibilities TO metalift_app;
        GRANT SELECT, INSERT ON metalift.staff_responsibility_events TO metalift_app;
        GRANT SELECT, INSERT, UPDATE ON metalift.site_workflows,
            metalift.site_workflow_assignments, metalift.site_workflow_steps,
            metalift.site_workflow_forms, metalift.site_workflow_events,
            metalift.site_workflow_notices, metalift.site_workflow_issues,
            metalift.site_workflow_deliveries, metalift.site_workflow_evidence,
            metalift.contract_payment_receipts,
            metalift.service_maintenance_templates TO metalift_app;
        GRANT SELECT ON metalift.site_workflow_legacy_snapshots TO metalift_app;
        GRANT SELECT, INSERT ON metalift.service_schedule_change_history TO metalift_app;
        GRANT UPDATE (total_amount) ON metalift.contracts TO metalift_app;
        GRANT SELECT ON metalift.user_accounts TO metalift_app;
    END IF;
END;
$$;

COMMIT;
