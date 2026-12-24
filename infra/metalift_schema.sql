-- Schema PostgreSQL cho phần xác thực của Meta Lift.
-- File này khai báo ba bảng backend đang truy vấn:
--   1. user_accounts: tài khoản và thông tin đăng nhập.
--   2. login_attempts: số lần đăng nhập thất bại theo từng định danh.
--   3. auth_refresh_tokens: phiên refresh token.
--   4. api_idempotency: kết quả command ghi được giữ trong 24 giờ.
--   5. audit_events: nhật ký thao tác ghi, ứng dụng chỉ có quyền thêm.
--
-- compose.yaml gắn file này làm script khởi tạo PostgreSQL.
--
-- Tạo user_accounts trước auth_refresh_tokens vì bảng token có khóa ngoại
-- trỏ đến tài khoản. BEGIN và COMMIT giúp áp dụng toàn bộ schema trong một
-- transaction.

BEGIN;

CREATE SCHEMA IF NOT EXISTS metalift;

COMMENT ON SCHEMA metalift IS
    'Schema PostgreSQL dùng cho các bảng backend hiện đang truy vấn.';

-- Tài khoản người dùng và thông tin cần cho đăng nhập.
CREATE TABLE IF NOT EXISTS metalift.user_accounts (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(), -- Mã tài khoản.
    display_name TEXT NOT NULL,                    -- Tên hiển thị.
    role TEXT NOT NULL,                            -- Vai trò của tài khoản.
    username VARCHAR(100),                         -- Tên đăng nhập, nếu có.
    phone VARCHAR(16),                             -- Số điện thoại, nếu có.
    password_hash TEXT,                            -- Hash mật khẩu Argon2id.
    is_active BOOLEAN NOT NULL DEFAULT FALSE,      -- Tài khoản có được phép đăng nhập không.
    last_login_at TIMESTAMPTZ,                     -- Lần đăng nhập gần nhất.
    created_at TIMESTAMPTZ NOT NULL DEFAULT now(), -- Thời điểm tạo tài khoản.
    updated_at TIMESTAMPTZ NOT NULL DEFAULT now(), -- Lần cập nhật tài khoản gần nhất.
    CONSTRAINT ck_user_accounts_role
        CHECK (role IN ('SALE', 'ADMIN', 'TECHNICIAN', 'CUSTOMER')),
    -- Username và số điện thoại phải đúng định dạng. Nếu tài khoản có mật
    -- khẩu thì chỉ lưu hash Argon2id; tài khoản đang hoạt động phải có hash.
    CONSTRAINT ck_user_accounts_login CHECK (
        (username IS NULL OR username ~ '^[A-Za-z][A-Za-z0-9_.-]{0,99}$')
        AND (phone IS NULL OR phone ~ '^[+][1-9][0-9]{7,14}$')
        AND (
            password_hash IS NULL
            OR (
                password_hash LIKE '$argon2id$%'
                AND (username IS NOT NULL OR phone IS NOT NULL)
            )
        )
        AND (NOT is_active OR password_hash IS NOT NULL)
    )
);

-- Không cho phép trùng username (không phân biệt chữ hoa/thường) hoặc số điện thoại.
CREATE UNIQUE INDEX IF NOT EXISTS ux_user_accounts_username
    ON metalift.user_accounts (lower(username))
    WHERE username IS NOT NULL;

CREATE UNIQUE INDEX IF NOT EXISTS ux_user_accounts_phone
    ON metalift.user_accounts (phone)
    WHERE phone IS NOT NULL;

-- Lưu bộ đếm đăng nhập thất bại để giới hạn số lần thử.
-- expires_at cho biết khi nào bộ đếm hết hiệu lực.
CREATE TABLE IF NOT EXISTS metalift.login_attempts (
    bucket TEXT PRIMARY KEY, -- Khóa định danh bộ đếm đăng nhập.
    failures INTEGER NOT NULL DEFAULT 0 CHECK (failures >= 0), -- Số lần đăng nhập thất bại.
    expires_at TIMESTAMPTZ NOT NULL -- Thời điểm bộ đếm hết hiệu lực.
);

CREATE INDEX IF NOT EXISTS ix_login_attempts_expires_at
    ON metalift.login_attempts (expires_at);

-- Lưu hash refresh token thay vì token gốc.
-- Mỗi dòng thuộc một tài khoản và một phiên; consumed_at, revoked_at dùng
-- để theo dõi token đã dùng hoặc phiên đã bị thu hồi.
CREATE TABLE IF NOT EXISTS metalift.auth_refresh_tokens (
    token_hash TEXT PRIMARY KEY, -- Hash của refresh token, không lưu token gốc.
    session_id UUID NOT NULL,    -- Mã phiên đăng nhập.
    user_id UUID NOT NULL        -- Tài khoản sở hữu phiên.
        REFERENCES metalift.user_accounts(id) ON DELETE CASCADE,
    issued_at TIMESTAMPTZ NOT NULL DEFAULT clock_timestamp(), -- Thời điểm phát hành.
    expires_at TIMESTAMPTZ NOT NULL,                          -- Thời điểm hết hạn.
    consumed_at TIMESTAMPTZ,                                  -- Thời điểm token được dùng.
    revoked_at TIMESTAMPTZ,                                   -- Thời điểm phiên bị thu hồi.
    CONSTRAINT ck_auth_refresh_tokens_hash
        CHECK (token_hash ~ '^[0-9a-f]{64}$'),
    CONSTRAINT ck_auth_refresh_tokens_expiry
        CHECK (expires_at > issued_at)
);

-- Hỗ trợ tìm các token theo phiên và dọn token đã hết hạn.
CREATE INDEX IF NOT EXISTS ix_auth_refresh_tokens_session_id
    ON metalift.auth_refresh_tokens (session_id);

CREATE INDEX IF NOT EXISTS ix_auth_refresh_tokens_expires_at
    ON metalift.auth_refresh_tokens (expires_at);

-- Lưu fingerprint và kết quả an toàn của command; không lưu request body.
CREATE TABLE IF NOT EXISTS metalift.api_idempotency (
    actor_id UUID NOT NULL
        REFERENCES metalift.user_accounts(id) ON DELETE CASCADE,
    operation VARCHAR(100) NOT NULL,
    idempotency_key VARCHAR(128) NOT NULL,
    request_hash CHAR(64) NOT NULL,
    response_status SMALLINT,
    response_data JSONB,
    created_at TIMESTAMPTZ NOT NULL DEFAULT clock_timestamp(),
    expires_at TIMESTAMPTZ NOT NULL,
    PRIMARY KEY (actor_id, operation, idempotency_key),
    CONSTRAINT ck_api_idempotency_hash
        CHECK (request_hash ~ '^[0-9a-f]{64}$'),
    CONSTRAINT ck_api_idempotency_response
        CHECK (
            (response_status IS NULL AND response_data IS NULL)
            OR (
                response_status IS NOT NULL
                AND response_status BETWEEN 200 AND 599
                AND response_data IS NOT NULL
            )
        ),
    CONSTRAINT ck_api_idempotency_expiry
        CHECK (expires_at > created_at)
);

CREATE INDEX IF NOT EXISTS ix_api_idempotency_actor_expires_at
    ON metalift.api_idempotency (actor_id, expires_at);

-- Lưu metadata audit mà không chứa password, token hoặc request body.
CREATE TABLE IF NOT EXISTS metalift.audit_events (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    actor_id UUID NOT NULL,
    actor_role VARCHAR(32) NOT NULL,
    action VARCHAR(100) NOT NULL,
    entity_type VARCHAR(100) NOT NULL,
    entity_id UUID NOT NULL,
    occurred_at TIMESTAMPTZ NOT NULL DEFAULT clock_timestamp(),
    reason TEXT,
    changes JSONB NOT NULL DEFAULT '{}'::jsonb,
    CONSTRAINT ck_audit_events_changes_object
        CHECK (jsonb_typeof(changes) = 'object')
);

CREATE INDEX IF NOT EXISTS ix_audit_events_actor_occurred_at
    ON metalift.audit_events (actor_id, occurred_at DESC);

CREATE INDEX IF NOT EXISTS ix_audit_events_entity_occurred_at
    ON metalift.audit_events (entity_type, entity_id, occurred_at DESC);

COMMIT;
