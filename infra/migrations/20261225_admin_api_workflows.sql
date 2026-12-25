-- Bổ sung dữ liệu và quyền phục vụ toàn bộ API Admin; không xóa dữ liệu hiện có.
BEGIN;

ALTER TABLE metalift.audit_events
    ADD COLUMN IF NOT EXISTS reason TEXT;

ALTER TABLE metalift.user_accounts
    ADD COLUMN IF NOT EXISTS admin_scope VARCHAR(32);

UPDATE metalift.user_accounts
SET admin_scope = 'GLOBAL'
WHERE role = 'ADMIN' AND admin_scope IS NULL;

UPDATE metalift.user_accounts
SET admin_scope = NULL
WHERE role <> 'ADMIN' AND admin_scope IS NOT NULL;

DO $$
BEGIN
    IF NOT EXISTS (
        SELECT 1 FROM pg_constraint
        WHERE conname = 'ck_user_accounts_admin_scope'
          AND conrelid = 'metalift.user_accounts'::regclass
    ) THEN
        ALTER TABLE metalift.user_accounts
            ADD CONSTRAINT ck_user_accounts_admin_scope CHECK (
                (role = 'ADMIN' AND admin_scope IS NOT NULL
                    AND admin_scope IN ('GLOBAL', 'SALES_MANAGER'))
                OR (role <> 'ADMIN' AND admin_scope IS NULL)
            );
    END IF;
END;
$$;

CREATE TABLE IF NOT EXISTS metalift.admin_managed_sales (
    admin_id UUID NOT NULL REFERENCES metalift.user_accounts(id) ON DELETE CASCADE,
    sale_id UUID NOT NULL REFERENCES metalift.user_accounts(id) ON DELETE CASCADE,
    created_at TIMESTAMPTZ NOT NULL DEFAULT clock_timestamp(),
    PRIMARY KEY (admin_id, sale_id),
    CONSTRAINT ck_admin_managed_sales_distinct CHECK (admin_id <> sale_id)
);

CREATE INDEX IF NOT EXISTS ix_admin_managed_sales_sale_id
    ON metalift.admin_managed_sales (sale_id, admin_id);

CREATE TABLE IF NOT EXISTS metalift.leads (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    sale_id UUID NOT NULL REFERENCES metalift.user_accounts(id),
    phone VARCHAR(16) NOT NULL,
    full_name VARCHAR(255) NOT NULL,
    age INTEGER NOT NULL CHECK (age > 0),
    address TEXT NOT NULL,
    objective TEXT NOT NULL,
    initial_potential VARCHAR(64) NOT NULL,
    created_at TIMESTAMPTZ NOT NULL DEFAULT clock_timestamp(),
    updated_at TIMESTAMPTZ NOT NULL DEFAULT clock_timestamp()
);

CREATE INDEX IF NOT EXISTS ix_leads_sale_created_at
    ON metalift.leads (sale_id, created_at DESC);

CREATE TABLE IF NOT EXISTS metalift.customer_insights (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    lead_id UUID NOT NULL REFERENCES metalift.leads(id) ON DELETE CASCADE,
    potential VARCHAR(32) NOT NULL CHECK (
        potential IN ('HOT', 'WARM', 'COOL', 'COLD', 'NOT_INTERESTED')
    ),
    sentiment VARCHAR(64) NOT NULL,
    approach_advice TEXT NOT NULL,
    analyzed_at TIMESTAMPTZ NOT NULL DEFAULT clock_timestamp()
);

CREATE INDEX IF NOT EXISTS ix_customer_insights_lead_analyzed_at
    ON metalift.customer_insights (lead_id, analyzed_at DESC);

CREATE TABLE IF NOT EXISTS metalift.care_evaluations (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    sale_id UUID NOT NULL REFERENCES metalift.user_accounts(id),
    lead_id UUID NOT NULL REFERENCES metalift.leads(id) ON DELETE CASCADE,
    score NUMERIC(8, 2) NOT NULL CHECK (score >= 0),
    max_score NUMERIC(8, 2) NOT NULL CHECK (max_score > 0 AND score <= max_score),
    passed BOOLEAN NOT NULL,
    criteria JSONB NOT NULL DEFAULT '[]'::jsonb CHECK (jsonb_typeof(criteria) = 'array'),
    evaluated_at TIMESTAMPTZ NOT NULL DEFAULT clock_timestamp()
);

CREATE INDEX IF NOT EXISTS ix_care_evaluations_sale_evaluated_at
    ON metalift.care_evaluations (sale_id, evaluated_at DESC);

CREATE INDEX IF NOT EXISTS ix_care_evaluations_lead_evaluated_at
    ON metalift.care_evaluations (lead_id, evaluated_at DESC);

CREATE TABLE IF NOT EXISTS metalift.contract_creation_requests (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    lead_id UUID NOT NULL REFERENCES metalift.leads(id),
    sale_id UUID NOT NULL REFERENCES metalift.user_accounts(id),
    customer_name VARCHAR(255) NOT NULL,
    customer_age INTEGER NOT NULL CHECK (customer_age > 0),
    national_id VARCHAR(32) NOT NULL,
    customer_address TEXT NOT NULL,
    service_name VARCHAR(255) NOT NULL,
    status VARCHAR(32) NOT NULL DEFAULT 'PENDING'
        CHECK (status IN ('PENDING', 'APPROVED', 'REJECTED', 'NEEDS_INFO')),
    decision VARCHAR(32) CHECK (
        decision IS NULL OR decision IN ('APPROVE', 'REJECT', 'REQUEST_CHANGES')
    ),
    reason TEXT,
    decided_by UUID REFERENCES metalift.user_accounts(id),
    decided_at TIMESTAMPTZ,
    submitted_at TIMESTAMPTZ NOT NULL DEFAULT clock_timestamp()
);

CREATE INDEX IF NOT EXISTS ix_contract_creation_requests_status_submitted_at
    ON metalift.contract_creation_requests (status, submitted_at DESC);

CREATE INDEX IF NOT EXISTS ix_contract_creation_requests_sale_submitted_at
    ON metalift.contract_creation_requests (sale_id, submitted_at DESC);

CREATE TABLE IF NOT EXISTS metalift.projects (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    sale_id UUID NOT NULL REFERENCES metalift.user_accounts(id),
    created_at TIMESTAMPTZ NOT NULL DEFAULT clock_timestamp(),
    stage VARCHAR(32) NOT NULL DEFAULT 'HANDOVER'
        CHECK (stage IN ('HANDOVER', 'INITIAL_SURVEY', 'CONSTRUCTION_TO_OH', 'INSTALLATION', 'COMPLETED')),
    owner_full_name VARCHAR(255),
    owner_phone VARCHAR(16),
    owner_address TEXT,
    owner_age INTEGER CHECK (owner_age IS NULL OR owner_age > 0),
    owner_national_id VARCHAR(32),
    owner_service_name VARCHAR(255),
    owner_notes TEXT
);

CREATE INDEX IF NOT EXISTS ix_projects_sale_created_at
    ON metalift.projects (sale_id, created_at DESC);

CREATE TABLE IF NOT EXISTS metalift.project_requests (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    project_id UUID NOT NULL REFERENCES metalift.projects(id),
    sale_id UUID NOT NULL REFERENCES metalift.user_accounts(id),
    owner_details JSONB NOT NULL CHECK (jsonb_typeof(owner_details) = 'object'),
    status VARCHAR(32) NOT NULL DEFAULT 'SUBMITTED'
        CHECK (status IN ('SUBMITTED', 'ASSIGNED')),
    submitted_at TIMESTAMPTZ NOT NULL DEFAULT clock_timestamp()
);

CREATE INDEX IF NOT EXISTS ix_project_requests_status_submitted_at
    ON metalift.project_requests (status, submitted_at DESC);

CREATE INDEX IF NOT EXISTS ix_project_requests_project_submitted_at
    ON metalift.project_requests (project_id, submitted_at DESC);

CREATE TABLE IF NOT EXISTS metalift.sites (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    project_id UUID NOT NULL REFERENCES metalift.projects(id) ON DELETE CASCADE,
    address TEXT NOT NULL,
    latitude DOUBLE PRECISION CHECK (latitude IS NULL OR latitude BETWEEN -90 AND 90),
    longitude DOUBLE PRECISION CHECK (longitude IS NULL OR longitude BETWEEN -180 AND 180),
    created_at TIMESTAMPTZ NOT NULL DEFAULT clock_timestamp()
);

ALTER TABLE metalift.sites
    ADD COLUMN IF NOT EXISTS created_at TIMESTAMPTZ NOT NULL DEFAULT clock_timestamp();

CREATE INDEX IF NOT EXISTS ix_sites_project_id ON metalift.sites (project_id, id);

CREATE TABLE IF NOT EXISTS metalift.technical_assignments (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    request_id UUID NOT NULL REFERENCES metalift.project_requests(id),
    project_id UUID NOT NULL REFERENCES metalift.projects(id),
    technician_id UUID NOT NULL REFERENCES metalift.user_accounts(id),
    assigned_by UUID NOT NULL REFERENCES metalift.user_accounts(id),
    assigned_at TIMESTAMPTZ NOT NULL DEFAULT clock_timestamp(),
    status VARCHAR(32) NOT NULL DEFAULT 'ACTIVE' CHECK (status IN ('ACTIVE', 'REPLACED')),
    reason TEXT
);

CREATE UNIQUE INDEX IF NOT EXISTS ux_technical_assignments_active_project
    ON metalift.technical_assignments (project_id) WHERE status = 'ACTIVE';

CREATE INDEX IF NOT EXISTS ix_technical_assignments_request_assigned_at
    ON metalift.technical_assignments (request_id, assigned_at DESC);

CREATE INDEX IF NOT EXISTS ix_technical_assignments_technician_status
    ON metalift.technical_assignments (technician_id, status);

CREATE TABLE IF NOT EXISTS metalift.visit_schedules (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    site_id UUID NOT NULL REFERENCES metalift.sites(id),
    project_id UUID NOT NULL REFERENCES metalift.projects(id),
    technician_id UUID NOT NULL REFERENCES metalift.user_accounts(id),
    scheduled_at TIMESTAMPTZ NOT NULL,
    purpose VARCHAR(32) NOT NULL CHECK (purpose IN ('INITIAL_SURVEY', 'PIT', 'CONSTRUCTION_CHECK')),
    status VARCHAR(32) NOT NULL DEFAULT 'SCHEDULED'
        CHECK (status IN ('SCHEDULED', 'CANCELLED', 'SUPERSEDED')),
    replaces_schedule_id UUID REFERENCES metalift.visit_schedules(id),
    created_at TIMESTAMPTZ NOT NULL DEFAULT clock_timestamp()
);

CREATE INDEX IF NOT EXISTS ix_visit_schedules_project_scheduled_at
    ON metalift.visit_schedules (project_id, scheduled_at);

CREATE INDEX IF NOT EXISTS ix_visit_schedules_technician_scheduled_at
    ON metalift.visit_schedules (technician_id, scheduled_at);

CREATE TABLE IF NOT EXISTS metalift.schedule_change_requests (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    schedule_id UUID NOT NULL REFERENCES metalift.visit_schedules(id),
    project_id UUID NOT NULL REFERENCES metalift.projects(id),
    requested_action VARCHAR(32) NOT NULL CHECK (requested_action IN ('RESCHEDULE', 'CANCEL')),
    status VARCHAR(32) NOT NULL DEFAULT 'PENDING'
        CHECK (status IN ('PENDING', 'APPROVED', 'REJECTED')),
    requested_at TIMESTAMPTZ NOT NULL DEFAULT clock_timestamp(),
    requester_id UUID NOT NULL REFERENCES metalift.user_accounts(id),
    requester_role VARCHAR(32) NOT NULL,
    reason TEXT NOT NULL,
    requested_datetime TIMESTAMPTZ,
    decision_reason TEXT,
    decided_by UUID REFERENCES metalift.user_accounts(id),
    decided_at TIMESTAMPTZ
);

CREATE INDEX IF NOT EXISTS ix_schedule_change_requests_status_requested_at
    ON metalift.schedule_change_requests (status, requested_at DESC);

CREATE TABLE IF NOT EXISTS metalift.site_visits (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    schedule_id UUID NOT NULL REFERENCES metalift.visit_schedules(id),
    project_id UUID NOT NULL REFERENCES metalift.projects(id),
    site_id UUID NOT NULL REFERENCES metalift.sites(id),
    technician_id UUID NOT NULL REFERENCES metalift.user_accounts(id),
    gps_status VARCHAR(32) NOT NULL DEFAULT 'MISSING'
        CHECK (gps_status IN ('WITHIN_RANGE', 'OUT_OF_RANGE', 'MISSING')),
    distance_meters NUMERIC(10, 2) CHECK (distance_meters IS NULL OR distance_meters >= 0),
    review_status VARCHAR(32) NOT NULL DEFAULT 'PENDING'
        CHECK (review_status IN ('PENDING', 'APPROVED', 'REJECTED', 'OVERRIDDEN')),
    technician_confirmed_at TIMESTAMPTZ,
    visited_at TIMESTAMPTZ NOT NULL DEFAULT clock_timestamp(),
    visit_recognized BOOLEAN NOT NULL DEFAULT FALSE,
    decided_by UUID REFERENCES metalift.user_accounts(id),
    decided_at TIMESTAMPTZ,
    reason TEXT,
    UNIQUE (schedule_id)
);

CREATE INDEX IF NOT EXISTS ix_site_visits_review_status_visited_at
    ON metalift.site_visits (review_status, visited_at DESC);

CREATE INDEX IF NOT EXISTS ix_site_visits_project_visited_at
    ON metalift.site_visits (project_id, visited_at DESC);

CREATE TABLE IF NOT EXISTS metalift.location_checks (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    site_visit_id UUID NOT NULL REFERENCES metalift.site_visits(id) ON DELETE CASCADE,
    latitude DOUBLE PRECISION NOT NULL CHECK (latitude BETWEEN -90 AND 90),
    longitude DOUBLE PRECISION NOT NULL CHECK (longitude BETWEEN -180 AND 180),
    checked_at TIMESTAMPTZ NOT NULL DEFAULT clock_timestamp(),
    distance_meters NUMERIC(10, 2) CHECK (distance_meters IS NULL OR distance_meters >= 0)
);

CREATE INDEX IF NOT EXISTS ix_location_checks_visit_checked_at
    ON metalift.location_checks (site_visit_id, checked_at);

CREATE TABLE IF NOT EXISTS metalift.visit_feedback (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    site_visit_id UUID NOT NULL REFERENCES metalift.site_visits(id),
    project_id UUID NOT NULL REFERENCES metalift.projects(id),
    technician_id UUID NOT NULL REFERENCES metalift.user_accounts(id),
    customer_id UUID NOT NULL REFERENCES metalift.user_accounts(id),
    customer_display_name VARCHAR(255) NOT NULL,
    rating SMALLINT NOT NULL CHECK (rating BETWEEN 1 AND 5),
    comment TEXT,
    submitted_at TIMESTAMPTZ NOT NULL DEFAULT clock_timestamp()
);

CREATE INDEX IF NOT EXISTS ix_visit_feedback_project_submitted_at
    ON metalift.visit_feedback (project_id, submitted_at DESC);

CREATE INDEX IF NOT EXISTS ix_visit_feedback_technician_submitted_at
    ON metalift.visit_feedback (technician_id, submitted_at DESC);

CREATE TABLE IF NOT EXISTS metalift.admin_notifications (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    recipient_admin_id UUID NOT NULL REFERENCES metalift.user_accounts(id) ON DELETE CASCADE,
    kind VARCHAR(64) NOT NULL CHECK (
        kind IN ('CONTRACT_REQUEST', 'PROJECT_REQUEST', 'SCHEDULE_CHANGE_REQUEST',
                 'LOCATION_REVIEW', 'AI_FINDING', 'AI_INSTRUCTION_REQUEST')
    ),
    message TEXT NOT NULL,
    created_at TIMESTAMPTZ NOT NULL DEFAULT clock_timestamp(),
    sent_at TIMESTAMPTZ,
    read_at TIMESTAMPTZ,
    related_entity_type VARCHAR(100),
    related_entity_id UUID
);

CREATE INDEX IF NOT EXISTS ix_admin_notifications_recipient_created_at
    ON metalift.admin_notifications (recipient_admin_id, created_at DESC);

CREATE INDEX IF NOT EXISTS ix_admin_notifications_unread
    ON metalift.admin_notifications (recipient_admin_id, created_at DESC)
    WHERE read_at IS NULL;

CREATE TABLE IF NOT EXISTS metalift.ai_review_findings (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    summary TEXT NOT NULL,
    detected_at TIMESTAMPTZ NOT NULL DEFAULT clock_timestamp(),
    subject_type VARCHAR(32) NOT NULL CHECK (
        subject_type IN ('SALE', 'TECHNICIAN', 'CUSTOMER', 'PROJECT')
    ),
    subject_id UUID,
    requires_instruction BOOLEAN NOT NULL DEFAULT FALSE
);

CREATE INDEX IF NOT EXISTS ix_ai_review_findings_detected_at
    ON metalift.ai_review_findings (detected_at DESC);

CREATE TABLE IF NOT EXISTS metalift.ai_instruction_requests (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    finding_id UUID NOT NULL REFERENCES metalift.ai_review_findings(id),
    question TEXT NOT NULL,
    requested_at TIMESTAMPTZ NOT NULL DEFAULT clock_timestamp(),
    status VARCHAR(32) NOT NULL DEFAULT 'WAITING' CHECK (status IN ('WAITING', 'ANSWERED'))
);

CREATE INDEX IF NOT EXISTS ix_ai_instruction_requests_status_requested_at
    ON metalift.ai_instruction_requests (status, requested_at DESC);

CREATE INDEX IF NOT EXISTS ix_ai_instruction_requests_finding
    ON metalift.ai_instruction_requests (finding_id, requested_at DESC);

CREATE TABLE IF NOT EXISTS metalift.admin_instructions (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    request_id UUID NOT NULL UNIQUE REFERENCES metalift.ai_instruction_requests(id),
    content TEXT NOT NULL CHECK (length(btrim(content)) > 0),
    issued_by UUID NOT NULL REFERENCES metalift.user_accounts(id),
    issued_at TIMESTAMPTZ NOT NULL DEFAULT clock_timestamp()
);

CREATE TABLE IF NOT EXISTS metalift.ai_instruction_outbox (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    instruction_id UUID NOT NULL UNIQUE REFERENCES metalift.admin_instructions(id),
    status VARCHAR(32) NOT NULL DEFAULT 'PENDING' CHECK (status IN ('PENDING', 'ACKNOWLEDGED')),
    created_at TIMESTAMPTZ NOT NULL DEFAULT clock_timestamp(),
    acknowledged_at TIMESTAMPTZ
);

CREATE TABLE IF NOT EXISTS metalift.reminder_series (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    schedule_id UUID NOT NULL REFERENCES metalift.visit_schedules(id),
    status VARCHAR(32) NOT NULL DEFAULT 'ACTIVE' CHECK (status IN ('ACTIVE', 'SUPERSEDED')),
    day_count SMALLINT NOT NULL DEFAULT 3 CHECK (day_count = 3),
    created_at TIMESTAMPTZ NOT NULL DEFAULT clock_timestamp()
);

CREATE UNIQUE INDEX IF NOT EXISTS ux_reminder_series_active_schedule
    ON metalift.reminder_series (schedule_id) WHERE status = 'ACTIVE';

CREATE TABLE IF NOT EXISTS metalift.reminder_outbox (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    series_id UUID NOT NULL REFERENCES metalift.reminder_series(id) ON DELETE CASCADE,
    recipient_user_id UUID NOT NULL REFERENCES metalift.user_accounts(id),
    scheduled_date DATE NOT NULL,
    status VARCHAR(32) NOT NULL DEFAULT 'PENDING'
        CHECK (status IN ('PENDING', 'SUPERSEDED')),
    created_at TIMESTAMPTZ NOT NULL DEFAULT clock_timestamp(),
    UNIQUE (series_id, recipient_user_id, scheduled_date)
);

CREATE INDEX IF NOT EXISTS ix_reminder_outbox_status_scheduled_date
    ON metalift.reminder_outbox (status, scheduled_date);

DO $$
BEGIN
    IF EXISTS (SELECT 1 FROM pg_roles WHERE rolname = 'metalift_app') THEN
        EXECUTE 'GRANT SELECT, INSERT, UPDATE, DELETE ON metalift.admin_managed_sales TO metalift_app';
        EXECUTE 'GRANT SELECT ON metalift.leads, metalift.customer_insights, metalift.care_evaluations TO metalift_app';
        EXECUTE 'GRANT SELECT, UPDATE ON metalift.contract_creation_requests TO metalift_app';
        EXECUTE 'GRANT SELECT ON metalift.projects, metalift.sites TO metalift_app';
        EXECUTE 'GRANT SELECT, UPDATE ON metalift.project_requests TO metalift_app';
        EXECUTE 'GRANT SELECT, INSERT, UPDATE ON metalift.technical_assignments TO metalift_app';
        EXECUTE 'GRANT SELECT, INSERT, UPDATE ON metalift.visit_schedules TO metalift_app';
        EXECUTE 'GRANT SELECT, UPDATE ON metalift.schedule_change_requests TO metalift_app';
        EXECUTE 'GRANT SELECT, UPDATE ON metalift.site_visits TO metalift_app';
        EXECUTE 'GRANT SELECT ON metalift.location_checks, metalift.visit_feedback TO metalift_app';
        EXECUTE 'GRANT SELECT, INSERT, UPDATE ON metalift.admin_notifications TO metalift_app';
        EXECUTE 'GRANT SELECT ON metalift.ai_review_findings TO metalift_app';
        EXECUTE 'GRANT SELECT, UPDATE ON metalift.ai_instruction_requests TO metalift_app';
        EXECUTE 'GRANT SELECT, INSERT ON metalift.admin_instructions TO metalift_app';
        EXECUTE 'GRANT SELECT, INSERT, UPDATE ON metalift.ai_instruction_outbox TO metalift_app';
        EXECUTE 'GRANT SELECT, INSERT, UPDATE ON metalift.reminder_series, metalift.reminder_outbox TO metalift_app';
    END IF;
END;
$$;

COMMIT;
