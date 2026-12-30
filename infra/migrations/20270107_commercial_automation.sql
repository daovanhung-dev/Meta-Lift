BEGIN;

CREATE TABLE IF NOT EXISTS metalift.commercial_price_books (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    name VARCHAR(160) NOT NULL CHECK (length(btrim(name)) > 0),
    version INTEGER NOT NULL CHECK (version > 0),
    vat_rate_basis_points INTEGER NOT NULL CHECK (vat_rate_basis_points BETWEEN 0 AND 10000),
    valid_from DATE NOT NULL,
    valid_until DATE,
    status VARCHAR(16) NOT NULL DEFAULT 'DRAFT'
        CHECK (status IN ('DRAFT','ACTIVE','INACTIVE')),
    created_by UUID NOT NULL REFERENCES metalift.user_accounts(id),
    approved_by UUID REFERENCES metalift.user_accounts(id),
    created_at TIMESTAMPTZ NOT NULL DEFAULT clock_timestamp(),
    updated_at TIMESTAMPTZ NOT NULL DEFAULT clock_timestamp(),
    CHECK (valid_until IS NULL OR valid_until >= valid_from),
    UNIQUE (name, version)
);

CREATE TABLE IF NOT EXISTS metalift.commercial_price_items (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    price_book_id UUID NOT NULL REFERENCES metalift.commercial_price_books(id) ON DELETE CASCADE,
    code VARCHAR(64) NOT NULL,
    label VARCHAR(255) NOT NULL CHECK (length(btrim(label)) > 0),
    unit VARCHAR(32) NOT NULL DEFAULT 'bộ',
    unit_price BIGINT NOT NULL CHECK (unit_price >= 0),
    elevator_type VARCHAR(16) CHECK (elevator_type IS NULL OR elevator_type IN ('GLASS','MASONRY')),
    capacity_from_kg INTEGER CHECK (capacity_from_kg IS NULL OR capacity_from_kg > 0),
    capacity_to_kg INTEGER CHECK (capacity_to_kg IS NULL OR capacity_to_kg > 0),
    base_stops SMALLINT CHECK (base_stops IS NULL OR base_stops > 0),
    stop_unit_price BIGINT NOT NULL DEFAULT 0 CHECK (stop_unit_price >= 0),
    is_required BOOLEAN NOT NULL DEFAULT FALSE,
    sort_order SMALLINT NOT NULL DEFAULT 0,
    created_at TIMESTAMPTZ NOT NULL DEFAULT clock_timestamp(),
    UNIQUE (price_book_id, code),
    CHECK (capacity_to_kg IS NULL OR capacity_from_kg IS NULL
        OR capacity_to_kg >= capacity_from_kg)
);
CREATE INDEX IF NOT EXISTS ix_commercial_price_items_book
    ON metalift.commercial_price_items(price_book_id, sort_order, code);
CREATE UNIQUE INDEX IF NOT EXISTS ux_commercial_one_active_price_book
    ON metalift.commercial_price_books ((status)) WHERE status = 'ACTIVE';

CREATE TABLE IF NOT EXISTS metalift.lift_proposals (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    lead_id UUID NOT NULL REFERENCES metalift.leads(id) ON DELETE CASCADE,
    sale_id UUID NOT NULL REFERENCES metalift.user_accounts(id),
    version INTEGER NOT NULL CHECK (version > 0),
    status VARCHAR(16) NOT NULL DEFAULT 'DRAFT'
        CHECK (status IN ('DRAFT','PRICED','QUOTED','ARCHIVED')),
    payload JSONB NOT NULL CHECK (jsonb_typeof(payload) = 'object'),
    created_at TIMESTAMPTZ NOT NULL DEFAULT clock_timestamp(),
    updated_at TIMESTAMPTZ NOT NULL DEFAULT clock_timestamp(),
    UNIQUE (lead_id, version)
);
CREATE INDEX IF NOT EXISTS ix_lift_proposals_sale
    ON metalift.lift_proposals(sale_id, created_at DESC);

CREATE TABLE IF NOT EXISTS metalift.commercial_quotations (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    lead_id UUID NOT NULL REFERENCES metalift.leads(id),
    sale_id UUID NOT NULL REFERENCES metalift.user_accounts(id),
    proposal_id UUID NOT NULL REFERENCES metalift.lift_proposals(id),
    price_book_id UUID NOT NULL REFERENCES metalift.commercial_price_books(id),
    version INTEGER NOT NULL CHECK (version > 0),
    status VARCHAR(20) NOT NULL DEFAULT 'DRAFT'
        CHECK (status IN ('DRAFT','PENDING_APPROVAL','NEEDS_CHANGES','APPROVED',
                          'SENT','ACCEPTED','REJECTED','EXPIRED')),
    line_items JSONB NOT NULL CHECK (jsonb_typeof(line_items) = 'array'),
    subtotal BIGINT NOT NULL CHECK (subtotal >= 0),
    discount_amount BIGINT NOT NULL DEFAULT 0 CHECK (discount_amount >= 0),
    discount_reason TEXT,
    vat_rate_basis_points INTEGER NOT NULL CHECK (vat_rate_basis_points BETWEEN 0 AND 10000),
    vat_amount BIGINT NOT NULL CHECK (vat_amount >= 0),
    total_amount BIGINT NOT NULL CHECK (total_amount >= 0),
    valid_until DATE NOT NULL,
    decision_reason TEXT,
    created_at TIMESTAMPTZ NOT NULL DEFAULT clock_timestamp(),
    submitted_at TIMESTAMPTZ,
    decided_at TIMESTAMPTZ,
    decided_by UUID REFERENCES metalift.user_accounts(id),
    accepted_at TIMESTAMPTZ,
    accepted_by UUID REFERENCES metalift.user_accounts(id),
    UNIQUE (lead_id, version),
    CHECK (discount_amount <= subtotal),
    CHECK (total_amount = subtotal - discount_amount + vat_amount)
);
CREATE INDEX IF NOT EXISTS ix_commercial_quotations_sale_status
    ON metalift.commercial_quotations(sale_id, status, created_at DESC);
CREATE INDEX IF NOT EXISTS ix_commercial_quotations_admin_queue
    ON metalift.commercial_quotations(status, submitted_at DESC);

CREATE TABLE IF NOT EXISTS metalift.commercial_documents (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    document_type VARCHAR(24) NOT NULL CHECK (document_type IN (
        'DRAWING','QUOTATION','CONTRACT','PAYMENT_REQUEST','PAYMENT_RECEIPT')),
    parent_type VARCHAR(24) NOT NULL CHECK (parent_type IN (
        'PROPOSAL','QUOTATION','CONTRACT','PAYMENT_REQUEST','PAYMENT_RECEIPT')),
    parent_id UUID NOT NULL,
    version INTEGER NOT NULL CHECK (version > 0),
    status VARCHAR(16) NOT NULL DEFAULT 'QUEUED'
        CHECK (status IN ('QUEUED','PROCESSING','READY','FAILED')),
    snapshot JSONB NOT NULL CHECK (jsonb_typeof(snapshot) = 'object'),
    docx_storage_key VARCHAR(128),
    pdf_storage_key VARCHAR(128),
    sha256 CHAR(64),
    error_code VARCHAR(64),
    created_by UUID NOT NULL REFERENCES metalift.user_accounts(id),
    created_at TIMESTAMPTZ NOT NULL DEFAULT clock_timestamp(),
    completed_at TIMESTAMPTZ,
    UNIQUE (parent_type, parent_id, document_type, version),
    CHECK ((status = 'READY') =
           (docx_storage_key IS NOT NULL AND pdf_storage_key IS NOT NULL AND sha256 IS NOT NULL))
);
CREATE INDEX IF NOT EXISTS ix_commercial_documents_parent
    ON metalift.commercial_documents(parent_type, parent_id, created_at DESC);

CREATE TABLE IF NOT EXISTS metalift.commercial_payment_requests (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    contract_id UUID NOT NULL REFERENCES metalift.contracts(id) ON DELETE CASCADE,
    site_id UUID REFERENCES metalift.sites(id) ON DELETE SET NULL,
    installment VARCHAR(16) NOT NULL
        CHECK (installment IN ('DEPOSIT','PRODUCTION','DELIVERY','HANDOVER')),
    target_percent SMALLINT NOT NULL CHECK (target_percent BETWEEN 0 AND 100),
    cumulative_due BIGINT NOT NULL CHECK (cumulative_due >= 0),
    amount BIGINT NOT NULL CHECK (amount > 0),
    status VARCHAR(16) NOT NULL DEFAULT 'DRAFT'
        CHECK (status IN ('DRAFT','ISSUED','SENT','CANCELLED','SATISFIED')),
    sequence_number INTEGER NOT NULL DEFAULT 1 CHECK (sequence_number > 0),
    created_by UUID REFERENCES metalift.user_accounts(id),
    issued_by UUID REFERENCES metalift.user_accounts(id),
    sent_by UUID REFERENCES metalift.user_accounts(id),
    sent_at TIMESTAMPTZ,
    evidence_refs JSONB NOT NULL DEFAULT '[]'::jsonb
        CHECK (jsonb_typeof(evidence_refs) = 'array'),
    created_at TIMESTAMPTZ NOT NULL DEFAULT clock_timestamp(),
    issued_at TIMESTAMPTZ,
    UNIQUE (contract_id, installment, sequence_number),
    CHECK ((status IN ('SENT','SATISFIED')) = (sent_by IS NOT NULL AND sent_at IS NOT NULL))
);
CREATE INDEX IF NOT EXISTS ix_commercial_payment_requests_contract
    ON metalift.commercial_payment_requests(contract_id, created_at DESC);
CREATE UNIQUE INDEX IF NOT EXISTS ux_commercial_payment_requests_open_installment
    ON metalift.commercial_payment_requests(contract_id, installment)
    WHERE status IN ('DRAFT','ISSUED','SENT');

ALTER TABLE metalift.contract_creation_requests
    ADD COLUMN IF NOT EXISTS quotation_id UUID
        REFERENCES metalift.commercial_quotations(id) ON DELETE RESTRICT;
ALTER TABLE metalift.contracts
    ADD COLUMN IF NOT EXISTS commercial_quote_id UUID
        REFERENCES metalift.commercial_quotations(id) ON DELETE RESTRICT;
ALTER TABLE metalift.site_workflow_tasks
    ADD COLUMN IF NOT EXISTS payment_request_id UUID
        REFERENCES metalift.commercial_payment_requests(id) ON DELETE RESTRICT;
ALTER TABLE metalift.contract_payment_receipts
    ADD COLUMN IF NOT EXISTS confirmation_document_id UUID
        REFERENCES metalift.commercial_documents(id) ON DELETE RESTRICT;

CREATE TABLE IF NOT EXISTS metalift.commercial_profiles (
    id SMALLINT PRIMARY KEY DEFAULT 1 CHECK (id = 1),
    company_name VARCHAR(255) NOT NULL DEFAULT 'CHƯA CẤU HÌNH TÊN PHÁP NHÂN',
    company_address TEXT NOT NULL DEFAULT '',
    tax_code VARCHAR(32) NOT NULL DEFAULT '',
    representative VARCHAR(255) NOT NULL DEFAULT '',
    bank_name VARCHAR(255) NOT NULL DEFAULT '',
    bank_account_name VARCHAR(255) NOT NULL DEFAULT '',
    bank_account_number VARCHAR(64) NOT NULL DEFAULT '',
    updated_by UUID REFERENCES metalift.user_accounts(id),
    updated_at TIMESTAMPTZ NOT NULL DEFAULT clock_timestamp()
);
INSERT INTO metalift.commercial_profiles(id) VALUES (1) ON CONFLICT (id) DO NOTHING;

CREATE TABLE IF NOT EXISTS metalift.commercial_document_deliveries (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    document_id UUID NOT NULL REFERENCES metalift.commercial_documents(id) ON DELETE RESTRICT,
    sale_id UUID NOT NULL REFERENCES metalift.user_accounts(id),
    channel VARCHAR(24) NOT NULL CHECK (channel IN ('IN_PERSON','ZALO','EMAIL','OTHER')),
    external_reference TEXT,
    evidence_refs JSONB NOT NULL CHECK (jsonb_typeof(evidence_refs) = 'array'),
    delivered_at TIMESTAMPTZ NOT NULL,
    created_at TIMESTAMPTZ NOT NULL DEFAULT clock_timestamp(),
    CHECK (length(trim(external_reference)) > 0 OR jsonb_array_length(evidence_refs) > 0)
);
CREATE INDEX IF NOT EXISTS ix_commercial_document_deliveries_document
    ON metalift.commercial_document_deliveries(document_id, delivered_at DESC);

DO $$
BEGIN
    IF EXISTS (SELECT 1 FROM pg_roles WHERE rolname = 'metalift_app') THEN
        GRANT SELECT, INSERT, UPDATE ON metalift.commercial_price_books,
            metalift.commercial_price_items, metalift.lift_proposals,
            metalift.commercial_quotations, metalift.commercial_documents,
            metalift.commercial_payment_requests, metalift.commercial_profiles,
            metalift.commercial_document_deliveries TO metalift_app;
    END IF;
END;
$$;

COMMIT;
