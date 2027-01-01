BEGIN;

-- Bổ sung ghim phiên chat để Admin giữ các hội thoại quan trọng ở đầu danh sách.
ALTER TABLE metalift.ai_chat_sessions
    ADD COLUMN IF NOT EXISTS is_pinned BOOLEAN NOT NULL DEFAULT FALSE;

CREATE INDEX IF NOT EXISTS ix_ai_chat_sessions_admin_pinned_updated
    ON metalift.ai_chat_sessions (admin_id, is_pinned DESC, updated_at DESC);

-- Bổ sung payload cấu trúc (KPI, deep-link hành động, gợi ý hỏi tiếp, metadata phản hồi) cho tin nhắn AI.
ALTER TABLE metalift.ai_chat_messages
    ADD COLUMN IF NOT EXISTS metrics JSONB NOT NULL DEFAULT '[]'::jsonb,
    ADD COLUMN IF NOT EXISTS action_links JSONB NOT NULL DEFAULT '[]'::jsonb,
    ADD COLUMN IF NOT EXISTS follow_ups JSONB NOT NULL DEFAULT '[]'::jsonb,
    ADD COLUMN IF NOT EXISTS meta_info JSONB NOT NULL DEFAULT '{}'::jsonb;

DO $$
BEGIN
    IF NOT EXISTS (
        SELECT 1 FROM pg_constraint
        WHERE conname = 'ai_chat_messages_structured_json_check'
          AND conrelid = 'metalift.ai_chat_messages'::regclass
    ) THEN
        ALTER TABLE metalift.ai_chat_messages
            ADD CONSTRAINT ai_chat_messages_structured_json_check CHECK (
                jsonb_typeof(metrics) = 'array'
                AND jsonb_typeof(action_links) = 'array'
                AND jsonb_typeof(follow_ups) = 'array'
                AND jsonb_typeof(meta_info) = 'object'
            );
    END IF;
END;
$$;

-- Cấp quyền DELETE trên 2 bảng chat AI để Admin chủ động xóa phiên trò chuyện cũ.
DO $$
BEGIN
    IF EXISTS (SELECT 1 FROM pg_roles WHERE rolname = 'metalift_app') THEN
        GRANT SELECT, INSERT, UPDATE, DELETE ON metalift.ai_chat_sessions, metalift.ai_chat_messages TO metalift_app;
    END IF;
END;
$$;

COMMIT;
