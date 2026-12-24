BEGIN;

CREATE TABLE IF NOT EXISTS metalift.lead_communications (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    lead_id UUID NOT NULL REFERENCES metalift.leads(id),
    sale_id UUID NOT NULL REFERENCES metalift.user_accounts(id),
    sender_user_id UUID NOT NULL REFERENCES metalift.user_accounts(id),
    kind VARCHAR(16) NOT NULL CHECK (kind IN ('CALL', 'MESSAGE')),
    channel VARCHAR(24) NOT NULL CHECK (
        channel IN ('PHONE', 'SMS', 'ZALO', 'IN_APP_CALL')
    ),
    direction VARCHAR(16) NOT NULL DEFAULT 'OUTBOUND'
        CHECK (direction IN ('INBOUND', 'OUTBOUND')),
    occurred_at TIMESTAMPTZ NOT NULL,
    duration_seconds INTEGER CHECK (duration_seconds IS NULL OR duration_seconds >= 0),
    content_text TEXT,
    content_ref TEXT,
    recording_ref TEXT,
    recording_status VARCHAR(24) NOT NULL DEFAULT 'NOT_PROVIDED'
        CHECK (recording_status IN ('NOT_PROVIDED', 'AVAILABLE', 'UNAVAILABLE')),
    consent_captured BOOLEAN NOT NULL DEFAULT FALSE,
    consented_at TIMESTAMPTZ,
    transcript_text TEXT,
    analysis_status VARCHAR(24) NOT NULL DEFAULT 'UNAVAILABLE'
        CHECK (analysis_status IN ('QUEUED', 'RUNNING', 'SUCCEEDED', 'FAILED', 'UNAVAILABLE')),
    created_at TIMESTAMPTZ NOT NULL DEFAULT clock_timestamp(),
    updated_at TIMESTAMPTZ NOT NULL DEFAULT clock_timestamp(),
    CONSTRAINT ck_lead_communications_sender CHECK (sale_id = sender_user_id),
    CONSTRAINT ck_lead_communications_content CHECK (
        (content_text IS NOT NULL AND length(btrim(content_text)) > 0)
        OR recording_ref IS NOT NULL
    ),
    CONSTRAINT ck_lead_communications_recording_consent CHECK (
        recording_ref IS NULL
        OR (channel = 'IN_APP_CALL' AND consent_captured AND consented_at IS NOT NULL
            AND consented_at <= occurred_at)
    ),
    CONSTRAINT ck_lead_communications_message_channel CHECK (
        (kind = 'MESSAGE' AND channel IN ('SMS', 'ZALO'))
        OR (kind = 'CALL' AND channel IN ('PHONE', 'IN_APP_CALL'))
    )
);

CREATE INDEX IF NOT EXISTS ix_lead_communications_lead_occurred_at
    ON metalift.lead_communications (lead_id, occurred_at DESC, id DESC);
CREATE INDEX IF NOT EXISTS ix_lead_communications_sale_occurred_at
    ON metalift.lead_communications (sale_id, occurred_at DESC, id DESC);

ALTER TABLE metalift.care_evaluations
    ADD COLUMN IF NOT EXISTS communication_id UUID
        REFERENCES metalift.lead_communications(id);
ALTER TABLE metalift.customer_insights
    ADD COLUMN IF NOT EXISTS communication_id UUID
        REFERENCES metalift.lead_communications(id);
CREATE INDEX IF NOT EXISTS ix_care_evaluations_communication_evaluated_at
    ON metalift.care_evaluations (communication_id, evaluated_at DESC);
CREATE INDEX IF NOT EXISTS ix_customer_insights_communication_analyzed_at
    ON metalift.customer_insights (communication_id, analyzed_at DESC);

CREATE TABLE IF NOT EXISTS metalift.lead_follow_ups (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    lead_id UUID NOT NULL REFERENCES metalift.leads(id),
    sale_id UUID NOT NULL REFERENCES metalift.user_accounts(id),
    scheduled_at TIMESTAMPTZ NOT NULL,
    purpose TEXT,
    status VARCHAR(24) NOT NULL DEFAULT 'SCHEDULED'
        CHECK (status IN ('SCHEDULED', 'COMPLETED', 'CANCELLED')),
    completed_at TIMESTAMPTZ,
    related_communication_id UUID REFERENCES metalift.lead_communications(id),
    created_at TIMESTAMPTZ NOT NULL DEFAULT clock_timestamp(),
    updated_at TIMESTAMPTZ NOT NULL DEFAULT clock_timestamp(),
    CONSTRAINT ck_lead_follow_ups_completed CHECK (
        (status = 'COMPLETED' AND completed_at IS NOT NULL)
        OR (status <> 'COMPLETED' AND completed_at IS NULL)
    )
);
CREATE INDEX IF NOT EXISTS ix_lead_follow_ups_lead_scheduled_at
    ON metalift.lead_follow_ups (lead_id, scheduled_at DESC, id DESC);
CREATE INDEX IF NOT EXISTS ix_lead_follow_ups_sale_status_scheduled_at
    ON metalift.lead_follow_ups (sale_id, status, scheduled_at);

CREATE TABLE IF NOT EXISTS metalift.lead_follow_up_events (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    follow_up_id UUID NOT NULL REFERENCES metalift.lead_follow_ups(id),
    actor_id UUID NOT NULL REFERENCES metalift.user_accounts(id),
    previous_status VARCHAR(24),
    new_status VARCHAR(24) NOT NULL
        CHECK (new_status IN ('SCHEDULED', 'COMPLETED', 'CANCELLED')),
    reason TEXT,
    occurred_at TIMESTAMPTZ NOT NULL DEFAULT clock_timestamp()
);
CREATE INDEX IF NOT EXISTS ix_lead_follow_up_events_follow_up_occurred_at
    ON metalift.lead_follow_up_events (follow_up_id, occurred_at DESC);

ALTER TABLE metalift.user_accounts
    ADD COLUMN IF NOT EXISTS phone_verified_at TIMESTAMPTZ;

ALTER TABLE metalift.site_visits
    ADD COLUMN IF NOT EXISTS status VARCHAR(24) NOT NULL DEFAULT 'IN_PROGRESS';
UPDATE metalift.site_visits
SET status = CASE WHEN review_status = 'REJECTED' THEN 'REJECTED'
                  WHEN visit_recognized THEN 'COMPLETED' ELSE 'IN_PROGRESS' END
WHERE status = 'IN_PROGRESS';
ALTER TABLE metalift.site_visits
    DROP CONSTRAINT IF EXISTS site_visits_status_check;
ALTER TABLE metalift.site_visits
    ADD CONSTRAINT site_visits_status_check
        CHECK (status IN ('IN_PROGRESS', 'PENDING_LOCATION_REVIEW', 'COMPLETED', 'REJECTED'));
ALTER TABLE metalift.site_visits
    DROP CONSTRAINT IF EXISTS site_visits_review_status_check;
ALTER TABLE metalift.site_visits
    ADD CONSTRAINT site_visits_review_status_check
        CHECK (review_status IN ('NOT_REQUIRED', 'PENDING', 'APPROVED', 'REJECTED', 'OVERRIDDEN'));

ALTER TABLE metalift.location_checks
    ALTER COLUMN latitude DROP NOT NULL,
    ALTER COLUMN longitude DROP NOT NULL;
ALTER TABLE metalift.location_checks
    ADD COLUMN IF NOT EXISTS captured_at TIMESTAMPTZ,
    ADD COLUMN IF NOT EXISTS accuracy_meters NUMERIC(10, 2),
    ADD COLUMN IF NOT EXISTS gps_unavailable_reason TEXT,
    ADD COLUMN IF NOT EXISTS technician_confirmed_unavailable BOOLEAN NOT NULL DEFAULT FALSE;
ALTER TABLE metalift.location_checks
    DROP CONSTRAINT IF EXISTS ck_location_checks_coordinates_pair;
ALTER TABLE metalift.location_checks
    ADD CONSTRAINT ck_location_checks_coordinates_pair
        CHECK ((latitude IS NULL AND longitude IS NULL)
            OR (latitude IS NOT NULL AND longitude IS NOT NULL));
ALTER TABLE metalift.location_checks
    DROP CONSTRAINT IF EXISTS ck_location_checks_accuracy;
ALTER TABLE metalift.location_checks
    ADD CONSTRAINT ck_location_checks_accuracy
        CHECK (accuracy_meters IS NULL OR accuracy_meters >= 0);
ALTER TABLE metalift.location_checks
    DROP CONSTRAINT IF EXISTS ck_location_checks_evidence;
ALTER TABLE metalift.location_checks
    ADD CONSTRAINT ck_location_checks_evidence
        CHECK ((latitude IS NOT NULL AND captured_at IS NOT NULL AND accuracy_meters IS NOT NULL)
            OR (gps_unavailable_reason IS NOT NULL
                AND length(btrim(gps_unavailable_reason)) > 0
                AND technician_confirmed_unavailable));

CREATE TABLE IF NOT EXISTS metalift.customers (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    source_lead_id UUID NOT NULL UNIQUE REFERENCES metalift.leads(id),
    customer_account_id UUID UNIQUE REFERENCES metalift.user_accounts(id),
    full_name VARCHAR(255) NOT NULL,
    phone VARCHAR(16) NOT NULL,
    age INTEGER CHECK (age IS NULL OR age > 0),
    address TEXT NOT NULL,
    national_id VARCHAR(32),
    service_name VARCHAR(255) NOT NULL,
    created_at TIMESTAMPTZ NOT NULL DEFAULT clock_timestamp(),
    updated_at TIMESTAMPTZ NOT NULL DEFAULT clock_timestamp()
);
CREATE INDEX IF NOT EXISTS ix_customers_name_phone
    ON metalift.customers (lower(full_name), phone);

CREATE TABLE IF NOT EXISTS metalift.contracts (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    request_id UUID NOT NULL UNIQUE REFERENCES metalift.contract_creation_requests(id),
    lead_id UUID NOT NULL REFERENCES metalift.leads(id),
    sale_id UUID NOT NULL REFERENCES metalift.user_accounts(id),
    customer_id UUID REFERENCES metalift.customers(id),
    project_id UUID REFERENCES metalift.projects(id),
    status VARCHAR(24) NOT NULL DEFAULT 'PENDING_SIGNATURE'
        CHECK (status IN ('PENDING_SIGNATURE', 'SIGNED')),
    created_at TIMESTAMPTZ NOT NULL DEFAULT clock_timestamp(),
    updated_at TIMESTAMPTZ NOT NULL DEFAULT clock_timestamp()
);
CREATE INDEX IF NOT EXISTS ix_contracts_sale_status_created_at
    ON metalift.contracts (sale_id, status, created_at DESC, id DESC);
CREATE INDEX IF NOT EXISTS ix_contracts_customer_created_at
    ON metalift.contracts (customer_id, created_at DESC, id DESC);

ALTER TABLE metalift.projects
    ADD COLUMN IF NOT EXISTS customer_id UUID REFERENCES metalift.customers(id);
CREATE INDEX IF NOT EXISTS ix_projects_customer_created_at
    ON metalift.projects (customer_id, created_at DESC, id DESC);
CREATE UNIQUE INDEX IF NOT EXISTS ux_projects_id_customer
    ON metalift.projects (id, customer_id);
CREATE UNIQUE INDEX IF NOT EXISTS ux_sites_project_site
    ON metalift.sites (project_id, id);
ALTER TABLE metalift.contracts
    ADD CONSTRAINT ck_contract_project_customer_pair
        CHECK ((project_id IS NULL AND customer_id IS NULL)
            OR (project_id IS NOT NULL AND customer_id IS NOT NULL)),
    ADD CONSTRAINT fk_contract_project_customer
        FOREIGN KEY (project_id, customer_id)
        REFERENCES metalift.projects (id, customer_id);

CREATE TABLE IF NOT EXISTS metalift.contract_signing_records (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    contract_id UUID NOT NULL UNIQUE REFERENCES metalift.contracts(id),
    planned_date DATE NOT NULL,
    signed_at TIMESTAMPTZ,
    confirmed_at TIMESTAMPTZ,
    confirmed_by UUID REFERENCES metalift.user_accounts(id),
    status VARCHAR(24) NOT NULL DEFAULT 'SCHEDULED'
        CHECK (status IN ('SCHEDULED', 'CONFIRMED')),
    created_at TIMESTAMPTZ NOT NULL DEFAULT clock_timestamp(),
    updated_at TIMESTAMPTZ NOT NULL DEFAULT clock_timestamp(),
    CONSTRAINT ck_contract_signing_records_confirmation CHECK (
        (status = 'SCHEDULED' AND signed_at IS NULL AND confirmed_at IS NULL
            AND confirmed_by IS NULL)
        OR (status = 'CONFIRMED' AND signed_at IS NOT NULL AND confirmed_at IS NOT NULL
            AND confirmed_by IS NOT NULL)
    )
);
CREATE INDEX IF NOT EXISTS ix_contract_signing_records_planned_date
    ON metalift.contract_signing_records (planned_date, id);

CREATE TABLE IF NOT EXISTS metalift.contract_signing_evidence (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    signing_record_id UUID NOT NULL REFERENCES metalift.contract_signing_records(id),
    media_ref TEXT NOT NULL UNIQUE,
    content_type VARCHAR(64) NOT NULL CHECK (
        content_type IN ('image/jpeg', 'image/png', 'image/webp')
    ),
    size_bytes BIGINT NOT NULL CHECK (size_bytes > 0 AND size_bytes <= 10485760),
    captured_at TIMESTAMPTZ NOT NULL,
    uploaded_at TIMESTAMPTZ NOT NULL DEFAULT clock_timestamp(),
    created_by UUID NOT NULL REFERENCES metalift.user_accounts(id)
);
CREATE INDEX IF NOT EXISTS ix_contract_signing_evidence_record_uploaded_at
    ON metalift.contract_signing_evidence (signing_record_id, uploaded_at DESC);

CREATE TABLE IF NOT EXISTS metalift.contract_status_history (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    contract_id UUID NOT NULL REFERENCES metalift.contracts(id),
    previous_status VARCHAR(24),
    new_status VARCHAR(24) NOT NULL
        CHECK (new_status IN ('PENDING_SIGNATURE', 'SIGNED')),
    actor_id UUID NOT NULL REFERENCES metalift.user_accounts(id),
    occurred_at TIMESTAMPTZ NOT NULL DEFAULT clock_timestamp(),
    reason TEXT
);
CREATE INDEX IF NOT EXISTS ix_contract_status_history_contract_occurred_at
    ON metalift.contract_status_history (contract_id, occurred_at DESC);

DO $$
BEGIN
    IF EXISTS (
        SELECT 1 FROM metalift.project_requests
        GROUP BY project_id HAVING count(*) > 1
    ) THEN
        RAISE EXCEPTION 'Duplicate ProjectRequest rows exist for the same Project';
    END IF;
END;
$$;
CREATE UNIQUE INDEX IF NOT EXISTS ux_project_requests_project
    ON metalift.project_requests (project_id);

CREATE TABLE IF NOT EXISTS metalift.project_customer_links (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    project_id UUID NOT NULL REFERENCES metalift.projects(id) ON DELETE CASCADE,
    customer_id UUID NOT NULL REFERENCES metalift.customers(id),
    customer_account_id UUID NOT NULL REFERENCES metalift.user_accounts(id),
    linked_by UUID NOT NULL REFERENCES metalift.user_accounts(id),
    verified_at TIMESTAMPTZ NOT NULL,
    linked_at TIMESTAMPTZ NOT NULL DEFAULT clock_timestamp(),
    UNIQUE (project_id),
    CONSTRAINT fk_project_customer_links_customer
        FOREIGN KEY (project_id, customer_id)
        REFERENCES metalift.projects (id, customer_id)
);
CREATE INDEX IF NOT EXISTS ix_project_customer_links_customer
    ON metalift.project_customer_links (customer_id, linked_at DESC);

CREATE TABLE IF NOT EXISTS metalift.technical_contacts (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    project_id UUID NOT NULL REFERENCES metalift.projects(id),
    customer_account_id UUID NOT NULL REFERENCES metalift.user_accounts(id),
    technician_id UUID NOT NULL REFERENCES metalift.user_accounts(id),
    channel VARCHAR(24) NOT NULL
        CHECK (channel IN ('IN_APP_CALL', 'PHONE', 'MESSAGE', 'OTHER')),
    via_app BOOLEAN NOT NULL DEFAULT FALSE,
    occurred_at TIMESTAMPTZ NOT NULL,
    connected BOOLEAN NOT NULL,
    audio_ref TEXT,
    created_at TIMESTAMPTZ NOT NULL DEFAULT clock_timestamp(),
    CONSTRAINT ck_technical_contacts_audio_channel CHECK (
        audio_ref IS NULL OR (via_app AND channel = 'IN_APP_CALL')
    )
);
CREATE INDEX IF NOT EXISTS ix_technical_contacts_project_occurred_at
    ON metalift.technical_contacts (project_id, occurred_at DESC, id DESC);
CREATE INDEX IF NOT EXISTS ix_technical_contacts_technician_occurred_at
    ON metalift.technical_contacts (technician_id, occurred_at DESC, id DESC);

CREATE TABLE IF NOT EXISTS metalift.handover_supports (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    project_id UUID NOT NULL UNIQUE REFERENCES metalift.projects(id),
    customer_account_id UUID NOT NULL REFERENCES metalift.user_accounts(id),
    started_by UUID NOT NULL REFERENCES metalift.user_accounts(id),
    started_at TIMESTAMPTZ NOT NULL DEFAULT clock_timestamp(),
    status VARCHAR(16) NOT NULL DEFAULT 'OPEN' CHECK (status IN ('OPEN', 'CLOSED')),
    ended_at TIMESTAMPTZ,
    ended_by UUID REFERENCES metalift.user_accounts(id),
    closing_contact_id UUID REFERENCES metalift.technical_contacts(id),
    CONSTRAINT ck_handover_support_closure CHECK (
        (status = 'OPEN' AND ended_at IS NULL AND ended_by IS NULL
            AND closing_contact_id IS NULL)
        OR (status = 'CLOSED' AND ended_at IS NOT NULL AND ended_by IS NOT NULL
            AND closing_contact_id IS NOT NULL)
    )
);
CREATE INDEX IF NOT EXISTS ix_handover_supports_status_started_at
    ON metalift.handover_supports (status, started_at DESC, id DESC);

DO $$
BEGIN
    IF EXISTS (
        SELECT 1 FROM metalift.schedule_change_requests
        WHERE status = 'PENDING'
        GROUP BY schedule_id HAVING count(*) > 1
    ) THEN
        RAISE EXCEPTION 'Multiple pending schedule-change requests exist for one schedule';
    END IF;
END;
$$;
CREATE UNIQUE INDEX IF NOT EXISTS ux_schedule_change_requests_pending_schedule
    ON metalift.schedule_change_requests (schedule_id) WHERE status = 'PENDING';

CREATE TABLE IF NOT EXISTS metalift.site_conditions (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    site_visit_id UUID NOT NULL UNIQUE REFERENCES metalift.site_visits(id),
    project_id UUID NOT NULL REFERENCES metalift.projects(id),
    site_id UUID NOT NULL REFERENCES metalift.sites(id),
    technician_id UUID NOT NULL REFERENCES metalift.user_accounts(id),
    measurements JSONB NOT NULL CHECK (
        jsonb_typeof(measurements) = 'array' AND jsonb_array_length(measurements) > 0
    ),
    condition_notes TEXT NOT NULL CHECK (length(btrim(condition_notes)) > 0),
    recorded_at TIMESTAMPTZ NOT NULL DEFAULT clock_timestamp(),
    updated_at TIMESTAMPTZ NOT NULL DEFAULT clock_timestamp()
);
CREATE INDEX IF NOT EXISTS ix_site_conditions_project_site_recorded_at
    ON metalift.site_conditions (project_id, site_id, recorded_at DESC);

CREATE TABLE IF NOT EXISTS metalift.site_condition_versions (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    condition_id UUID NOT NULL REFERENCES metalift.site_conditions(id),
    version_number INTEGER NOT NULL CHECK (version_number > 0),
    measurements JSONB NOT NULL CHECK (jsonb_typeof(measurements) = 'array'),
    condition_notes TEXT NOT NULL,
    actor_id UUID NOT NULL REFERENCES metalift.user_accounts(id),
    occurred_at TIMESTAMPTZ NOT NULL DEFAULT clock_timestamp(),
    UNIQUE (condition_id, version_number)
);
CREATE INDEX IF NOT EXISTS ix_site_condition_versions_condition_version
    ON metalift.site_condition_versions (condition_id, version_number DESC);

CREATE TABLE IF NOT EXISTS metalift.construction_reports (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    project_id UUID NOT NULL REFERENCES metalift.projects(id),
    site_id UUID NOT NULL REFERENCES metalift.sites(id),
    site_visit_id UUID NOT NULL UNIQUE REFERENCES metalift.site_visits(id),
    oh_completed_at TIMESTAMPTZ NOT NULL,
    report_content TEXT NOT NULL CHECK (length(btrim(report_content)) > 0),
    submitted_by UUID NOT NULL REFERENCES metalift.user_accounts(id),
    completed_at TIMESTAMPTZ NOT NULL DEFAULT clock_timestamp(),
    created_at TIMESTAMPTZ NOT NULL DEFAULT clock_timestamp(),
    CONSTRAINT uq_construction_reports_site UNIQUE (site_id)
);
CREATE INDEX IF NOT EXISTS ix_construction_reports_project_completed_at
    ON metalift.construction_reports (project_id, completed_at DESC);

CREATE TABLE IF NOT EXISTS metalift.installation_checklist_templates (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    shaft_type VARCHAR(64) NOT NULL,
    version VARCHAR(64) NOT NULL,
    status VARCHAR(24) NOT NULL DEFAULT 'DRAFT'
        CHECK (status IN ('DRAFT', 'ACTIVE', 'RETIRED')),
    created_by UUID NOT NULL REFERENCES metalift.user_accounts(id),
    created_at TIMESTAMPTZ NOT NULL DEFAULT clock_timestamp(),
    activated_at TIMESTAMPTZ,
    UNIQUE (shaft_type, version)
);
CREATE UNIQUE INDEX IF NOT EXISTS ux_installation_templates_active_shaft
    ON metalift.installation_checklist_templates (shaft_type) WHERE status = 'ACTIVE';

CREATE TABLE IF NOT EXISTS metalift.project_installation_template_assignments (
    project_id UUID PRIMARY KEY REFERENCES metalift.projects(id) ON DELETE CASCADE,
    template_id UUID NOT NULL REFERENCES metalift.installation_checklist_templates(id),
    assigned_by UUID NOT NULL REFERENCES metalift.user_accounts(id),
    assigned_at TIMESTAMPTZ NOT NULL DEFAULT clock_timestamp()
);

CREATE TABLE IF NOT EXISTS metalift.installation_template_milestones (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    template_id UUID NOT NULL REFERENCES metalift.installation_checklist_templates(id)
        ON DELETE CASCADE,
    code VARCHAR(64) NOT NULL,
    name VARCHAR(255) NOT NULL,
    sequence INTEGER NOT NULL CHECK (sequence > 0),
    required BOOLEAN NOT NULL DEFAULT TRUE,
    scope_label TEXT,
    UNIQUE (template_id, code),
    UNIQUE (template_id, sequence)
);

CREATE TABLE IF NOT EXISTS metalift.installation_template_items (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    milestone_template_id UUID NOT NULL
        REFERENCES metalift.installation_template_milestones(id) ON DELETE CASCADE,
    code VARCHAR(64) NOT NULL,
    description TEXT NOT NULL,
    sequence INTEGER NOT NULL CHECK (sequence > 0),
    required BOOLEAN NOT NULL DEFAULT TRUE,
    UNIQUE (milestone_template_id, code),
    UNIQUE (milestone_template_id, sequence)
);

CREATE TABLE IF NOT EXISTS metalift.installation_plans (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    project_id UUID NOT NULL UNIQUE REFERENCES metalift.projects(id),
    template_id UUID NOT NULL REFERENCES metalift.installation_checklist_templates(id),
    agreed_start DATE,
    agreed_days INTEGER CHECK (agreed_days IS NULL OR agreed_days > 0),
    actual_start_at TIMESTAMPTZ,
    actual_end_at TIMESTAMPTZ,
    created_by UUID NOT NULL REFERENCES metalift.user_accounts(id),
    completed_by UUID REFERENCES metalift.user_accounts(id),
    created_at TIMESTAMPTZ NOT NULL DEFAULT clock_timestamp(),
    updated_at TIMESTAMPTZ NOT NULL DEFAULT clock_timestamp(),
    completed_at TIMESTAMPTZ,
    CONSTRAINT ck_installation_plan_completion CHECK (
        (completed_at IS NULL AND actual_end_at IS NULL AND completed_by IS NULL)
        OR (completed_at IS NOT NULL AND actual_end_at IS NOT NULL AND completed_by IS NOT NULL)
    )
);
CREATE INDEX IF NOT EXISTS ix_installation_plans_template_created_at
    ON metalift.installation_plans (template_id, created_at DESC);

CREATE TABLE IF NOT EXISTS metalift.installation_milestones (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    plan_id UUID NOT NULL REFERENCES metalift.installation_plans(id) ON DELETE CASCADE,
    site_id UUID REFERENCES metalift.sites(id),
    template_milestone_id UUID REFERENCES metalift.installation_template_milestones(id),
    code VARCHAR(64) NOT NULL,
    name VARCHAR(255) NOT NULL,
    sequence INTEGER NOT NULL CHECK (sequence > 0),
    required BOOLEAN NOT NULL,
    scope_label TEXT,
    completed_at TIMESTAMPTZ,
    completed_by UUID REFERENCES metalift.user_accounts(id),
    UNIQUE (plan_id, code),
    UNIQUE (plan_id, sequence),
    CONSTRAINT ck_installation_milestones_completion CHECK (
        (completed_at IS NULL AND completed_by IS NULL)
        OR (completed_at IS NOT NULL AND completed_by IS NOT NULL)
    )
);
CREATE INDEX IF NOT EXISTS ix_installation_milestones_plan_sequence
    ON metalift.installation_milestones (plan_id, sequence);

CREATE TABLE IF NOT EXISTS metalift.installation_checklist_items (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    milestone_id UUID NOT NULL REFERENCES metalift.installation_milestones(id)
        ON DELETE CASCADE,
    template_item_id UUID REFERENCES metalift.installation_template_items(id),
    code VARCHAR(64) NOT NULL,
    description TEXT NOT NULL,
    sequence INTEGER NOT NULL CHECK (sequence > 0),
    required BOOLEAN NOT NULL,
    applicable BOOLEAN NOT NULL DEFAULT TRUE,
    value TEXT,
    unit VARCHAR(64),
    completed_at TIMESTAMPTZ,
    completed_by UUID REFERENCES metalift.user_accounts(id),
    evidence_refs JSONB NOT NULL DEFAULT '[]'::jsonb
        CHECK (jsonb_typeof(evidence_refs) = 'array'),
    UNIQUE (milestone_id, code),
    UNIQUE (milestone_id, sequence),
    CONSTRAINT ck_installation_checklist_completion CHECK (
        (completed_at IS NULL AND completed_by IS NULL)
        OR (completed_at IS NOT NULL AND completed_by IS NOT NULL)
    )
);
CREATE INDEX IF NOT EXISTS ix_installation_checklist_items_milestone_sequence
    ON metalift.installation_checklist_items (milestone_id, sequence);

CREATE TABLE IF NOT EXISTS metalift.installation_progress_updates (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    plan_id UUID NOT NULL REFERENCES metalift.installation_plans(id) ON DELETE CASCADE,
    technician_id UUID NOT NULL REFERENCES metalift.user_accounts(id),
    details TEXT NOT NULL CHECK (length(btrim(details)) > 0),
    recorded_at TIMESTAMPTZ NOT NULL DEFAULT clock_timestamp()
);
CREATE INDEX IF NOT EXISTS ix_installation_progress_updates_plan_recorded_at
    ON metalift.installation_progress_updates (plan_id, recorded_at DESC, id DESC);

CREATE TABLE IF NOT EXISTS metalift.service_schedules (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    project_id UUID NOT NULL REFERENCES metalift.projects(id),
    site_id UUID NOT NULL REFERENCES metalift.sites(id),
    customer_id UUID NOT NULL REFERENCES metalift.customers(id),
    technician_id UUID REFERENCES metalift.user_accounts(id),
    service_kind VARCHAR(24) NOT NULL CHECK (service_kind IN ('MAINTENANCE', 'WARRANTY')),
    scheduled_at DATE NOT NULL,
    status VARCHAR(24) NOT NULL DEFAULT 'SCHEDULED'
        CHECK (status IN ('SCHEDULED', 'COMPLETED', 'CANCELLED')),
    completed_at TIMESTAMPTZ,
    next_schedule_id UUID REFERENCES metalift.service_schedules(id),
    created_by UUID NOT NULL REFERENCES metalift.user_accounts(id),
    created_at TIMESTAMPTZ NOT NULL DEFAULT clock_timestamp(),
    updated_at TIMESTAMPTZ NOT NULL DEFAULT clock_timestamp(),
    CONSTRAINT ck_service_schedules_completion CHECK (
        (status = 'COMPLETED' AND completed_at IS NOT NULL)
        OR (status <> 'COMPLETED' AND completed_at IS NULL)
    )
);
CREATE INDEX IF NOT EXISTS ix_service_schedules_project_scheduled_at
    ON metalift.service_schedules (project_id, scheduled_at DESC, id DESC);
CREATE INDEX IF NOT EXISTS ix_service_schedules_technician_scheduled_at
    ON metalift.service_schedules (technician_id, scheduled_at, id);
CREATE INDEX IF NOT EXISTS ix_service_schedules_status_scheduled_at
    ON metalift.service_schedules (status, scheduled_at, id);
ALTER TABLE metalift.service_schedules
    ADD CONSTRAINT fk_service_schedules_site_project
        FOREIGN KEY (project_id, site_id)
        REFERENCES metalift.sites (project_id, id),
    ADD CONSTRAINT fk_service_schedules_customer_project
        FOREIGN KEY (project_id, customer_id)
        REFERENCES metalift.projects (id, customer_id);

CREATE TABLE IF NOT EXISTS metalift.service_schedule_events (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    schedule_id UUID NOT NULL REFERENCES metalift.service_schedules(id),
    actor_id UUID NOT NULL REFERENCES metalift.user_accounts(id),
    previous_status VARCHAR(24),
    new_status VARCHAR(24) NOT NULL
        CHECK (new_status IN ('SCHEDULED', 'COMPLETED', 'CANCELLED')),
    reason TEXT,
    occurred_at TIMESTAMPTZ NOT NULL DEFAULT clock_timestamp()
);
CREATE INDEX IF NOT EXISTS ix_service_schedule_events_schedule_occurred_at
    ON metalift.service_schedule_events (schedule_id, occurred_at DESC);

CREATE TABLE IF NOT EXISTS metalift.service_records (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    schedule_id UUID NOT NULL UNIQUE REFERENCES metalift.service_schedules(id),
    technician_id UUID NOT NULL REFERENCES metalift.user_accounts(id),
    performed_at TIMESTAMPTZ NOT NULL,
    notes TEXT NOT NULL,
    checklist JSONB NOT NULL DEFAULT '[]'::jsonb CHECK (jsonb_typeof(checklist) = 'array'),
    evidence_refs JSONB NOT NULL DEFAULT '[]'::jsonb
        CHECK (jsonb_typeof(evidence_refs) = 'array'),
    completion_status VARCHAR(24) NOT NULL
        CHECK (completion_status IN ('COMPLETED', 'PARTIAL', 'UNABLE_TO_COMPLETE')),
    created_at TIMESTAMPTZ NOT NULL DEFAULT clock_timestamp()
);
CREATE INDEX IF NOT EXISTS ix_service_records_technician_performed_at
    ON metalift.service_records (technician_id, performed_at DESC);

CREATE TABLE IF NOT EXISTS metalift.service_reminder_outbox (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    schedule_id UUID NOT NULL REFERENCES metalift.service_schedules(id),
    recipient_user_id UUID NOT NULL REFERENCES metalift.user_accounts(id),
    scheduled_date DATE NOT NULL,
    status VARCHAR(24) NOT NULL DEFAULT 'PENDING'
        CHECK (status IN ('PENDING', 'SENT', 'FAILED', 'SUPERSEDED')),
    failure_code VARCHAR(64),
    sent_at TIMESTAMPTZ,
    created_at TIMESTAMPTZ NOT NULL DEFAULT clock_timestamp(),
    UNIQUE (schedule_id, recipient_user_id, scheduled_date),
    CONSTRAINT ck_service_reminder_sent_at CHECK (
        (status = 'SENT' AND sent_at IS NOT NULL)
        OR (status <> 'SENT' AND sent_at IS NULL)
    )
);
CREATE INDEX IF NOT EXISTS ix_service_reminder_outbox_due
    ON metalift.service_reminder_outbox (status, scheduled_date, id);

DO $$
BEGIN
    IF EXISTS (
        SELECT 1
        FROM metalift.visit_feedback
        GROUP BY customer_id, site_visit_id
        HAVING count(*) > 1
    ) THEN
        RAISE EXCEPTION
            'Duplicate VisitFeedback rows exist for the same customer and SiteVisit';
    END IF;
END;
$$;
CREATE UNIQUE INDEX IF NOT EXISTS ux_visit_feedback_customer_site_visit
    ON metalift.visit_feedback (customer_id, site_visit_id);

CREATE TABLE IF NOT EXISTS metalift.ai_instruction_executions (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    instruction_id UUID NOT NULL UNIQUE REFERENCES metalift.admin_instructions(id),
    status VARCHAR(24) NOT NULL DEFAULT 'PENDING'
        CHECK (status IN ('PENDING', 'PROCESSING', 'SUCCEEDED', 'FAILED', 'CANCELLED')),
    attempt_count INTEGER NOT NULL DEFAULT 0 CHECK (attempt_count >= 0),
    started_at TIMESTAMPTZ,
    finished_at TIMESTAMPTZ,
    result_summary TEXT,
    failure_code VARCHAR(64),
    failure_message TEXT,
    affected_resource_refs JSONB NOT NULL DEFAULT '[]'::jsonb
        CHECK (jsonb_typeof(affected_resource_refs) = 'array'),
    updated_at TIMESTAMPTZ NOT NULL DEFAULT clock_timestamp(),
    CONSTRAINT ck_ai_instruction_executions_terminal CHECK (
        (status IN ('SUCCEEDED', 'FAILED', 'CANCELLED') AND finished_at IS NOT NULL)
        OR (status IN ('PENDING', 'PROCESSING') AND finished_at IS NULL)
    )
);
CREATE INDEX IF NOT EXISTS ix_ai_instruction_executions_status_updated_at
    ON metalift.ai_instruction_executions (status, updated_at, id);

CREATE TABLE IF NOT EXISTS metalift.ai_instruction_execution_attempts (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    execution_id UUID NOT NULL REFERENCES metalift.ai_instruction_executions(id),
    attempt_number INTEGER NOT NULL CHECK (attempt_number > 0),
    status VARCHAR(24) NOT NULL
        CHECK (status IN ('PROCESSING', 'SUCCEEDED', 'FAILED', 'TIMED_OUT')),
    started_at TIMESTAMPTZ NOT NULL DEFAULT clock_timestamp(),
    finished_at TIMESTAMPTZ,
    failure_code VARCHAR(64),
    UNIQUE (execution_id, attempt_number)
);
CREATE INDEX IF NOT EXISTS ix_ai_instruction_attempts_execution_number
    ON metalift.ai_instruction_execution_attempts (execution_id, attempt_number DESC);

DO $$
BEGIN
    IF EXISTS (SELECT 1 FROM pg_roles WHERE rolname = 'metalift_app') THEN
        EXECUTE 'GRANT SELECT, INSERT, UPDATE ON metalift.leads, metalift.lead_communications, metalift.lead_follow_ups, metalift.lead_follow_up_events TO metalift_app';
        EXECUTE 'GRANT SELECT, INSERT, UPDATE ON metalift.customers, metalift.contracts, metalift.contract_signing_records, metalift.contract_signing_evidence, metalift.contract_status_history, metalift.project_customer_links, metalift.technical_contacts, metalift.handover_supports TO metalift_app';
        EXECUTE 'GRANT SELECT, INSERT, UPDATE ON metalift.site_conditions, metalift.site_condition_versions, metalift.construction_reports TO metalift_app';
        EXECUTE 'GRANT SELECT, INSERT, UPDATE ON metalift.installation_checklist_templates, metalift.installation_template_milestones, metalift.installation_template_items, metalift.project_installation_template_assignments, metalift.installation_plans, metalift.installation_milestones, metalift.installation_checklist_items, metalift.installation_progress_updates TO metalift_app';
        EXECUTE 'GRANT SELECT, INSERT, UPDATE ON metalift.service_schedules, metalift.service_schedule_events, metalift.service_records, metalift.service_reminder_outbox TO metalift_app';
        EXECUTE 'GRANT SELECT, INSERT, UPDATE ON metalift.ai_instruction_executions, metalift.ai_instruction_execution_attempts TO metalift_app';
        EXECUTE 'GRANT UPDATE (communication_id) ON metalift.care_evaluations, metalift.customer_insights TO metalift_app';
        EXECUTE 'GRANT INSERT ON metalift.visit_feedback TO metalift_app';
        EXECUTE 'GRANT INSERT ON metalift.schedule_change_requests TO metalift_app';
        EXECUTE 'GRANT INSERT ON metalift.contract_creation_requests TO metalift_app';
        EXECUTE 'GRANT INSERT ON metalift.project_requests, metalift.projects TO metalift_app';
        EXECUTE 'GRANT UPDATE (stage, customer_id) ON metalift.projects TO metalift_app';
        EXECUTE 'GRANT INSERT ON metalift.site_visits, metalift.location_checks TO metalift_app';
    END IF;
END;
$$;

COMMIT;
