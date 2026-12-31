BEGIN;

-- Theo dõi lịch sử các migration đã áp dụng vào database.
CREATE TABLE IF NOT EXISTS metalift.schema_migrations (
    filename TEXT PRIMARY KEY,
    checksum CHAR(64) NOT NULL CHECK (checksum ~ '^[0-9a-f]{64}$'),
    applied_at TIMESTAMPTZ NOT NULL DEFAULT clock_timestamp()
);

-- Bổ sung loại thông báo Admin khi có khách hàng tự đăng ký chờ duyệt.
ALTER TABLE metalift.admin_notifications
    DROP CONSTRAINT IF EXISTS admin_notifications_kind_check;
ALTER TABLE metalift.admin_notifications
    ADD CONSTRAINT admin_notifications_kind_check CHECK (
        kind IN (
            'CONTRACT_REQUEST',
            'PROJECT_REQUEST',
            'SCHEDULE_CHANGE_REQUEST',
            'LOCATION_REVIEW',
            'AI_FINDING',
            'AI_INSTRUCTION_REQUEST',
            'SERVICE_OVERDUE',
            'CUSTOMER_REGISTRATION'
        )
    );

-- Hàng đợi yêu cầu tự đăng ký tài khoản của khách hàng chờ Admin duyệt và phân công Sale.
CREATE TABLE IF NOT EXISTS metalift.customer_registration_requests (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    full_name VARCHAR(255) NOT NULL CHECK (length(btrim(full_name)) > 0),
    birth_year SMALLINT NOT NULL CHECK (birth_year BETWEEN 1900 AND 2100),
    phone VARCHAR(16) NOT NULL CHECK (phone ~ '^[+][1-9][0-9]{7,14}$'),
    username VARCHAR(100) NOT NULL CHECK (username ~ '^[A-Za-z][A-Za-z0-9_.-]{2,99}$'),
    password_hash TEXT NOT NULL CHECK (password_hash LIKE '$argon2id$%'),
    status VARCHAR(16) NOT NULL DEFAULT 'PENDING'
        CHECK (status IN ('PENDING', 'APPROVED', 'REJECTED')),
    assigned_sale_id UUID REFERENCES metalift.user_accounts(id),
    created_user_id UUID REFERENCES metalift.user_accounts(id),
    created_lead_id UUID REFERENCES metalift.leads(id),
    decision_reason TEXT,
    decided_by UUID REFERENCES metalift.user_accounts(id),
    decided_at TIMESTAMPTZ,
    created_at TIMESTAMPTZ NOT NULL DEFAULT clock_timestamp(),
    updated_at TIMESTAMPTZ NOT NULL DEFAULT clock_timestamp(),
    CONSTRAINT ck_customer_reg_decision CHECK (
        (status = 'PENDING' AND decided_at IS NULL AND decided_by IS NULL)
        OR (
            status = 'APPROVED'
            AND decided_at IS NOT NULL
            AND decided_by IS NOT NULL
            AND assigned_sale_id IS NOT NULL
            AND created_user_id IS NOT NULL
            AND created_lead_id IS NOT NULL
        )
        OR (
            status = 'REJECTED'
            AND decided_at IS NOT NULL
            AND decided_by IS NOT NULL
            AND decision_reason IS NOT NULL
            AND length(btrim(decision_reason)) > 0
        )
    )
);

CREATE UNIQUE INDEX IF NOT EXISTS ux_customer_reg_pending_username
    ON metalift.customer_registration_requests (lower(username))
    WHERE status = 'PENDING';

CREATE UNIQUE INDEX IF NOT EXISTS ux_customer_reg_pending_phone
    ON metalift.customer_registration_requests (phone)
    WHERE status = 'PENDING';

CREATE INDEX IF NOT EXISTS ix_customer_reg_status_created
    ON metalift.customer_registration_requests (status, created_at DESC);

-- Bổ sung thông tin liên hệ chân trang cho hồ sơ pháp nhân và xóa bỏ dữ liệu ngân hàng thanh toán.
ALTER TABLE metalift.commercial_profiles
    ADD COLUMN IF NOT EXISTS contact_info TEXT NOT NULL DEFAULT '';

UPDATE metalift.commercial_profiles
SET bank_name = '',
    bank_account_name = '',
    bank_account_number = ''
WHERE id = 1
  AND (bank_name <> '' OR bank_account_name <> '' OR bank_account_number <> '');

DO $$
BEGIN
    IF EXISTS (SELECT 1 FROM pg_roles WHERE rolname = 'metalift_app') THEN
        GRANT SELECT, INSERT, UPDATE ON metalift.customer_registration_requests TO metalift_app;
        GRANT SELECT ON metalift.schema_migrations TO metalift_app;
    END IF;
END;
$$;

COMMIT;
