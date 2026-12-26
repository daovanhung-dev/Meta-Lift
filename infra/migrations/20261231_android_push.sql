BEGIN;

CREATE TABLE IF NOT EXISTS metalift.push_devices (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    user_id UUID NOT NULL REFERENCES metalift.user_accounts(id) ON DELETE CASCADE,
    token VARCHAR(4096) NOT NULL UNIQUE,
    platform VARCHAR(16) NOT NULL CHECK (platform = 'ANDROID'),
    is_active BOOLEAN NOT NULL DEFAULT TRUE,
    created_at TIMESTAMPTZ NOT NULL DEFAULT clock_timestamp(),
    last_seen_at TIMESTAMPTZ NOT NULL DEFAULT clock_timestamp()
);
CREATE INDEX IF NOT EXISTS ix_push_devices_user_active
    ON metalift.push_devices(user_id) WHERE is_active;

CREATE TABLE IF NOT EXISTS metalift.push_delivery_outbox (
    id BIGSERIAL PRIMARY KEY,
    device_id UUID NOT NULL REFERENCES metalift.push_devices(id) ON DELETE CASCADE,
    user_id UUID NOT NULL REFERENCES metalift.user_accounts(id) ON DELETE CASCADE,
    source_table VARCHAR(32) NOT NULL CHECK (source_table IN (
        'admin_notifications','sale_notifications','engineer_notifications','guest_notifications'
    )),
    source_notification_id UUID NOT NULL,
    role VARCHAR(16) NOT NULL CHECK (role IN ('ADMIN','SALE','TECHNICIAN','CUSTOMER')),
    kind VARCHAR(64) NOT NULL,
    reference_type VARCHAR(32),
    reference_id UUID,
    status VARCHAR(16) NOT NULL DEFAULT 'PENDING'
        CHECK (status IN ('PENDING','SENT','FAILED')),
    attempt_count INTEGER NOT NULL DEFAULT 0 CHECK (attempt_count BETWEEN 0 AND 20),
    next_attempt_at TIMESTAMPTZ NOT NULL DEFAULT clock_timestamp(),
    created_at TIMESTAMPTZ NOT NULL DEFAULT clock_timestamp(),
    sent_at TIMESTAMPTZ,
    last_error VARCHAR(64),
    UNIQUE(device_id,source_table,source_notification_id)
);
CREATE INDEX IF NOT EXISTS ix_push_delivery_outbox_pending
    ON metalift.push_delivery_outbox(next_attempt_at,id) WHERE status='PENDING';

CREATE OR REPLACE FUNCTION metalift.enqueue_push_for_notification()
RETURNS TRIGGER
LANGUAGE plpgsql
AS $$
DECLARE
    recipient UUID;
    recipient_role VARCHAR(16);
    notice_kind VARCHAR(64);
    reference_kind VARCHAR(32);
    reference UUID;
    device RECORD;
BEGIN
    IF TG_TABLE_NAME = 'admin_notifications' THEN
        recipient := NEW.recipient_admin_id;
        recipient_role := 'ADMIN';
        notice_kind := NEW.kind;
        reference_kind := NEW.related_entity_type;
        reference := NEW.related_entity_id;
    ELSIF TG_TABLE_NAME = 'sale_notifications' THEN
        recipient := NEW.recipient_sale_id;
        recipient_role := 'SALE';
        notice_kind := NEW.kind;
        reference_kind := NEW.reference_type;
        reference := NEW.reference_id;
    ELSIF TG_TABLE_NAME = 'engineer_notifications' THEN
        recipient := NEW.recipient_technician_id;
        recipient_role := 'TECHNICIAN';
        notice_kind := NEW.kind;
        reference_kind := NEW.reference_type;
        reference := NEW.reference_id;
    ELSE
        recipient := NEW.recipient_user_id;
        recipient_role := 'CUSTOMER';
        notice_kind := NEW.kind;
        reference_kind := NEW.reference_type;
        reference := NEW.reference_id;
    END IF;

    FOR device IN
        SELECT id FROM metalift.push_devices WHERE user_id=recipient AND is_active
    LOOP
        INSERT INTO metalift.push_delivery_outbox(
            device_id,user_id,source_table,source_notification_id,role,kind,
            reference_type,reference_id
        ) VALUES (
            device.id,recipient,TG_TABLE_NAME,NEW.id,recipient_role,notice_kind,
            reference_kind,reference
        ) ON CONFLICT(device_id,source_table,source_notification_id) DO NOTHING;
    END LOOP;
    RETURN NEW;
END;
$$;

DROP TRIGGER IF EXISTS tr_admin_notifications_push ON metalift.admin_notifications;
CREATE TRIGGER tr_admin_notifications_push AFTER INSERT ON metalift.admin_notifications
    FOR EACH ROW EXECUTE FUNCTION metalift.enqueue_push_for_notification();
DROP TRIGGER IF EXISTS tr_sale_notifications_push ON metalift.sale_notifications;
CREATE TRIGGER tr_sale_notifications_push AFTER INSERT ON metalift.sale_notifications
    FOR EACH ROW EXECUTE FUNCTION metalift.enqueue_push_for_notification();
DROP TRIGGER IF EXISTS tr_engineer_notifications_push ON metalift.engineer_notifications;
CREATE TRIGGER tr_engineer_notifications_push AFTER INSERT ON metalift.engineer_notifications
    FOR EACH ROW EXECUTE FUNCTION metalift.enqueue_push_for_notification();
DROP TRIGGER IF EXISTS tr_guest_notifications_push ON metalift.guest_notifications;
CREATE TRIGGER tr_guest_notifications_push AFTER INSERT ON metalift.guest_notifications
    FOR EACH ROW EXECUTE FUNCTION metalift.enqueue_push_for_notification();

DO $$
BEGIN
    IF EXISTS (SELECT 1 FROM pg_roles WHERE rolname='metalift_app') THEN
        GRANT SELECT,INSERT,UPDATE,DELETE ON metalift.push_devices TO metalift_app;
        GRANT SELECT,INSERT,UPDATE ON metalift.push_delivery_outbox TO metalift_app;
        GRANT USAGE,SELECT ON SEQUENCE metalift.push_delivery_outbox_id_seq TO metalift_app;
    END IF;
END;
$$;

COMMIT;
