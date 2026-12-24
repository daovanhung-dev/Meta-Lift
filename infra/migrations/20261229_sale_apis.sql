-- Bổ sung nguồn dữ liệu bền vững cho Sale API và giữ nguyên dữ liệu hiện hành.
BEGIN;

ALTER TABLE metalift.leads DROP CONSTRAINT IF EXISTS leads_age_check;
ALTER TABLE metalift.leads DROP CONSTRAINT IF EXISTS ck_leads_age_range;
ALTER TABLE metalift.leads
    ADD CONSTRAINT ck_leads_age_range CHECK (age BETWEEN 0 AND 120);

ALTER TABLE metalift.contract_creation_requests
    DROP CONSTRAINT IF EXISTS contract_creation_requests_customer_age_check;
ALTER TABLE metalift.contract_creation_requests
    DROP CONSTRAINT IF EXISTS ck_contract_requests_customer_age_range;
ALTER TABLE metalift.contract_creation_requests
    ADD CONSTRAINT ck_contract_requests_customer_age_range
        CHECK (customer_age BETWEEN 0 AND 120);
ALTER TABLE metalift.contract_creation_requests
    ADD COLUMN IF NOT EXISTS updated_at TIMESTAMPTZ NOT NULL DEFAULT clock_timestamp();

ALTER TABLE metalift.projects DROP CONSTRAINT IF EXISTS projects_owner_age_check;
ALTER TABLE metalift.projects DROP CONSTRAINT IF EXISTS ck_projects_owner_age_range;
ALTER TABLE metalift.projects
    ADD CONSTRAINT ck_projects_owner_age_range
        CHECK (owner_age IS NULL OR owner_age BETWEEN 0 AND 120);

ALTER TABLE metalift.customers DROP CONSTRAINT IF EXISTS customers_age_check;
ALTER TABLE metalift.customers DROP CONSTRAINT IF EXISTS ck_customers_age_range;
ALTER TABLE metalift.customers
    ADD CONSTRAINT ck_customers_age_range CHECK (age IS NULL OR age BETWEEN 0 AND 120);

ALTER TABLE metalift.customer_insights
    DROP CONSTRAINT IF EXISTS customer_insights_potential_check;
ALTER TABLE metalift.customer_insights
    DROP CONSTRAINT IF EXISTS ck_customer_insights_potential;
ALTER TABLE metalift.customer_insights
    ADD CONSTRAINT ck_customer_insights_potential CHECK (
        potential IN ('HOT', 'WARM', 'COOL', 'COLD', 'UNKNOWN', 'NOT_INTERESTED')
    );
ALTER TABLE metalift.customer_insights
    ADD COLUMN IF NOT EXISTS evidence_refs JSONB NOT NULL DEFAULT '[]'::jsonb;
ALTER TABLE metalift.customer_insights
    DROP CONSTRAINT IF EXISTS ck_customer_insights_evidence_refs_array;
ALTER TABLE metalift.customer_insights
    ADD CONSTRAINT ck_customer_insights_evidence_refs_array
        CHECK (jsonb_typeof(evidence_refs) = 'array');

CREATE OR REPLACE FUNCTION metalift.touch_contract_creation_request_updated_at()
RETURNS TRIGGER
LANGUAGE plpgsql
AS $$
BEGIN
    NEW.updated_at := clock_timestamp();
    RETURN NEW;
END;
$$;

DROP TRIGGER IF EXISTS trg_contract_creation_requests_updated_at
    ON metalift.contract_creation_requests;
CREATE TRIGGER trg_contract_creation_requests_updated_at
    BEFORE UPDATE ON metalift.contract_creation_requests
    FOR EACH ROW
    EXECUTE FUNCTION metalift.touch_contract_creation_request_updated_at();

CREATE TABLE IF NOT EXISTS metalift.sale_analysis_operations (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    communication_id UUID NOT NULL UNIQUE REFERENCES metalift.lead_communications(id)
        ON DELETE CASCADE,
    status VARCHAR(16) NOT NULL DEFAULT 'QUEUED'
        CHECK (status IN ('QUEUED', 'RUNNING', 'SUCCEEDED', 'FAILED')),
    evaluation_id UUID REFERENCES metalift.care_evaluations(id),
    insight_id UUID REFERENCES metalift.customer_insights(id),
    failure_code VARCHAR(64),
    created_at TIMESTAMPTZ NOT NULL DEFAULT clock_timestamp(),
    completed_at TIMESTAMPTZ,
    CONSTRAINT ck_sale_analysis_operation_completed CHECK (
        (status IN ('QUEUED', 'RUNNING') AND completed_at IS NULL)
        OR (status IN ('SUCCEEDED', 'FAILED') AND completed_at IS NOT NULL)
    )
);
CREATE INDEX IF NOT EXISTS ix_sale_analysis_operations_status_created
    ON metalift.sale_analysis_operations (status, created_at, id);

CREATE TABLE IF NOT EXISTS metalift.sale_analysis_outbox (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    operation_id UUID NOT NULL UNIQUE REFERENCES metalift.sale_analysis_operations(id)
        ON DELETE CASCADE,
    event_type VARCHAR(64) NOT NULL DEFAULT 'SALE_CONVERSATION_ANALYSIS_REQUESTED'
        CHECK (event_type = 'SALE_CONVERSATION_ANALYSIS_REQUESTED'),
    payload JSONB NOT NULL CHECK (jsonb_typeof(payload) = 'object'),
    status VARCHAR(16) NOT NULL DEFAULT 'PENDING'
        CHECK (status IN ('PENDING', 'PROCESSING', 'PUBLISHED', 'FAILED')),
    attempt_count SMALLINT NOT NULL DEFAULT 0 CHECK (attempt_count >= 0),
    created_at TIMESTAMPTZ NOT NULL DEFAULT clock_timestamp(),
    published_at TIMESTAMPTZ,
    CONSTRAINT ck_sale_analysis_outbox_published CHECK (
        (status = 'PUBLISHED' AND published_at IS NOT NULL)
        OR (status <> 'PUBLISHED' AND published_at IS NULL)
    )
);
CREATE INDEX IF NOT EXISTS ix_sale_analysis_outbox_pending
    ON metalift.sale_analysis_outbox (created_at, id) WHERE status = 'PENDING';

CREATE TABLE IF NOT EXISTS metalift.media_assets (
    media_ref TEXT PRIMARY KEY,
    parent_type VARCHAR(32) NOT NULL CHECK (parent_type IN (
        'LEAD', 'LEAD_COMMUNICATION', 'CONTRACT_SIGNING_RECORD', 'PROJECT',
        'TECHNICAL_CONTACT'
    )),
    parent_id UUID NOT NULL,
    owner_user_id UUID NOT NULL REFERENCES metalift.user_accounts(id),
    content_type VARCHAR(128) NOT NULL,
    size_bytes BIGINT NOT NULL CHECK (size_bytes > 0),
    sha256 CHAR(64) NOT NULL CHECK (sha256 ~ '^[0-9a-f]{64}$'),
    storage_key TEXT UNIQUE,
    inline_content TEXT,
    created_by UUID NOT NULL REFERENCES metalift.user_accounts(id),
    created_at TIMESTAMPTZ NOT NULL DEFAULT clock_timestamp(),
    CONSTRAINT ck_media_asset_source CHECK (
        (storage_key IS NOT NULL AND inline_content IS NULL)
        OR (storage_key IS NULL AND inline_content IS NOT NULL)
    )
);
CREATE INDEX IF NOT EXISTS ix_media_assets_parent
    ON metalift.media_assets (parent_type, parent_id, created_at DESC);
CREATE INDEX IF NOT EXISTS ix_media_assets_owner_created
    ON metalift.media_assets (owner_user_id, created_at DESC);

CREATE TABLE IF NOT EXISTS metalift.sale_notifications (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    recipient_sale_id UUID NOT NULL REFERENCES metalift.user_accounts(id) ON DELETE CASCADE,
    kind VARCHAR(64) NOT NULL CHECK (kind IN (
        'CARE_INSIGHT', 'CONTRACT_REQUEST_DECISION', 'INITIAL_SURVEY_SCHEDULED'
    )),
    message TEXT NOT NULL CHECK (length(btrim(message)) > 0),
    created_at TIMESTAMPTZ NOT NULL DEFAULT clock_timestamp(),
    sent_at TIMESTAMPTZ,
    read_at TIMESTAMPTZ,
    reference_type VARCHAR(32) CHECK (
        reference_type IS NULL OR reference_type IN (
            'LEAD', 'CONVERSATION', 'CONTRACT_REQUEST', 'PROJECT', 'VISIT_SCHEDULE'
        )
    ),
    reference_id UUID,
    CONSTRAINT ck_sale_notification_reference_pair CHECK (
        (reference_type IS NULL AND reference_id IS NULL)
        OR (reference_type IS NOT NULL AND reference_id IS NOT NULL)
    )
);
CREATE INDEX IF NOT EXISTS ix_sale_notifications_recipient_created
    ON metalift.sale_notifications (recipient_sale_id, created_at DESC, id DESC);
CREATE INDEX IF NOT EXISTS ix_sale_notifications_recipient_unread
    ON metalift.sale_notifications (recipient_sale_id, created_at DESC, id DESC)
    WHERE read_at IS NULL;
CREATE UNIQUE INDEX IF NOT EXISTS ux_sale_notifications_reference_kind
    ON metalift.sale_notifications (recipient_sale_id, kind, reference_type, reference_id)
    WHERE reference_type IS NOT NULL;

DO $$
BEGIN
    IF EXISTS (SELECT 1 FROM pg_roles WHERE rolname = 'metalift_app') THEN
        EXECUTE 'GRANT SELECT, INSERT, UPDATE ON metalift.sale_analysis_operations TO metalift_app';
        EXECUTE 'GRANT SELECT, INSERT, UPDATE ON metalift.sale_analysis_outbox TO metalift_app';
        EXECUTE 'GRANT SELECT, INSERT ON metalift.media_assets TO metalift_app';
        EXECUTE 'GRANT SELECT, INSERT, UPDATE ON metalift.sale_notifications TO metalift_app';
        EXECUTE 'GRANT UPDATE ON metalift.customer_insights TO metalift_app';
        EXECUTE 'GRANT UPDATE ON metalift.contract_creation_requests TO metalift_app';
    END IF;
END;
$$;

COMMIT;
