BEGIN;
CREATE TABLE IF NOT EXISTS metalift.chat_invites (
 lead_id uuid PRIMARY KEY REFERENCES metalift.leads(id),
 code_hash text UNIQUE NOT NULL,
 expires_at timestamptz NOT NULL,
 revoked_at timestamptz
);
CREATE TABLE IF NOT EXISTS metalift.chat_messages (
 id bigint GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
 lead_id uuid NOT NULL REFERENCES metalift.leads(id),
 sender_id uuid REFERENCES metalift.user_accounts(id),
 recipient_id uuid REFERENCES metalift.user_accounts(id),
 client_id uuid NOT NULL,
 body text NOT NULL CHECK(length(btrim(body)) BETWEEN 1 AND 4000),
 created_at timestamptz NOT NULL DEFAULT clock_timestamp(),
 read_at timestamptz,
 UNIQUE(lead_id,client_id),
 CHECK(sender_id IS DISTINCT FROM recipient_id)
);
CREATE INDEX IF NOT EXISTS ix_chat_messages_lead ON metalift.chat_messages(lead_id,id);
ALTER TABLE metalift.lead_communications DROP CONSTRAINT IF EXISTS lead_communications_channel_check;
ALTER TABLE metalift.lead_communications ADD CONSTRAINT lead_communications_channel_check
 CHECK(channel IN ('PHONE','SMS','ZALO','IN_APP_CALL','IN_APP_CHAT'));
ALTER TABLE metalift.lead_communications DROP CONSTRAINT IF EXISTS ck_lead_communications_message_channel;
ALTER TABLE metalift.lead_communications ADD CONSTRAINT ck_lead_communications_message_channel
 CHECK((kind='MESSAGE' AND channel IN ('SMS','ZALO','IN_APP_CHAT')) OR
       (kind='CALL' AND channel IN ('PHONE','IN_APP_CALL')));
DO $$
BEGIN
 IF EXISTS (SELECT 1 FROM pg_roles WHERE rolname='metalift_app') THEN
  GRANT SELECT,INSERT,UPDATE ON metalift.chat_invites,metalift.chat_messages TO metalift_app;
 END IF;
END $$;
COMMIT;
