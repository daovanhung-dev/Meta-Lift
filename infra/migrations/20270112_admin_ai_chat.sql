BEGIN;

-- Bổ sung loại thông báo Admin khi AI gửi báo cáo/cảnh báo từ dữ liệu chỉ đọc.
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
            'CUSTOMER_REGISTRATION',
            'AI_CHAT_REPORT'
        )
    );

-- Lưu từng phiên trò chuyện giữa Admin và Trợ lý AI.
CREATE TABLE IF NOT EXISTS metalift.ai_chat_sessions (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    admin_id UUID NOT NULL REFERENCES metalift.user_accounts(id) ON DELETE CASCADE,
    title VARCHAR(200) NOT NULL CHECK (length(btrim(title)) > 0),
    created_at TIMESTAMPTZ NOT NULL DEFAULT clock_timestamp(),
    updated_at TIMESTAMPTZ NOT NULL DEFAULT clock_timestamp()
);

CREATE INDEX IF NOT EXISTS ix_ai_chat_sessions_admin_updated
    ON metalift.ai_chat_sessions (admin_id, updated_at DESC);

-- Lưu tin nhắn Admin và câu trả lời AI kèm nguồn dữ liệu đã đọc và cảnh báo.
CREATE TABLE IF NOT EXISTS metalift.ai_chat_messages (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    session_id UUID NOT NULL REFERENCES metalift.ai_chat_sessions(id) ON DELETE CASCADE,
    sender VARCHAR(16) NOT NULL CHECK (sender IN ('ADMIN', 'ASSISTANT')),
    content TEXT NOT NULL CHECK (length(btrim(content)) > 0),
    data_sources JSONB NOT NULL DEFAULT '[]'::jsonb
        CHECK (jsonb_typeof(data_sources) = 'array'),
    alerts JSONB NOT NULL DEFAULT '[]'::jsonb
        CHECK (jsonb_typeof(alerts) = 'array'),
    notified_admins BOOLEAN NOT NULL DEFAULT FALSE,
    created_at TIMESTAMPTZ NOT NULL DEFAULT clock_timestamp()
);

CREATE INDEX IF NOT EXISTS ix_ai_chat_messages_session_created
    ON metalift.ai_chat_messages (session_id, created_at ASC, id ASC);

DO $$
BEGIN
    IF EXISTS (SELECT 1 FROM pg_roles WHERE rolname = 'metalift_app') THEN
        GRANT SELECT, INSERT, UPDATE ON metalift.ai_chat_sessions, metalift.ai_chat_messages TO metalift_app;
    END IF;
END;
$$;

COMMIT;
