-- Bổ sung lịch sử định vị, snapshot GPS và thông báo cho API Engineer.
BEGIN;

ALTER TABLE metalift.sites
    ADD COLUMN IF NOT EXISTS location_updated_at TIMESTAMPTZ,
    ADD COLUMN IF NOT EXISTS location_updated_by UUID
        REFERENCES metalift.user_accounts(id);

CREATE TABLE IF NOT EXISTS metalift.site_location_history (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    site_id UUID NOT NULL REFERENCES metalift.sites(id),
    project_id UUID NOT NULL REFERENCES metalift.projects(id),
    previous_address TEXT NOT NULL,
    previous_latitude DOUBLE PRECISION,
    previous_longitude DOUBLE PRECISION,
    new_address TEXT NOT NULL,
    new_latitude DOUBLE PRECISION,
    new_longitude DOUBLE PRECISION,
    reason TEXT NOT NULL CHECK (length(btrim(reason)) > 0),
    actor_id UUID NOT NULL REFERENCES metalift.user_accounts(id),
    occurred_at TIMESTAMPTZ NOT NULL DEFAULT clock_timestamp(),
    CONSTRAINT ck_site_location_history_previous_coordinates CHECK (
        (previous_latitude IS NULL OR previous_latitude BETWEEN -90 AND 90)
        AND (previous_longitude IS NULL OR previous_longitude BETWEEN -180 AND 180)
    ),
    CONSTRAINT ck_site_location_history_new_coordinates CHECK (
        (new_latitude IS NULL OR new_latitude BETWEEN -90 AND 90)
        AND (new_longitude IS NULL OR new_longitude BETWEEN -180 AND 180)
    )
);
CREATE INDEX IF NOT EXISTS ix_site_location_history_site_occurred
    ON metalift.site_location_history (site_id, occurred_at DESC, id DESC);

ALTER TABLE metalift.location_checks
    ADD COLUMN IF NOT EXISTS target_latitude DOUBLE PRECISION,
    ADD COLUMN IF NOT EXISTS target_longitude DOUBLE PRECISION,
    ADD COLUMN IF NOT EXISTS review_status VARCHAR(24),
    ADD COLUMN IF NOT EXISTS reviewed_at TIMESTAMPTZ,
    ADD COLUMN IF NOT EXISTS review_reason TEXT;

ALTER TABLE metalift.location_checks
    DROP CONSTRAINT IF EXISTS ck_location_checks_target_coordinates;
ALTER TABLE metalift.location_checks
    DROP CONSTRAINT IF EXISTS ck_location_checks_review_status;
ALTER TABLE metalift.location_checks
    ADD CONSTRAINT ck_location_checks_target_coordinates CHECK (
        (target_latitude IS NULL AND target_longitude IS NULL)
        OR (target_latitude IS NOT NULL AND target_longitude IS NOT NULL
            AND target_latitude BETWEEN -90 AND 90
            AND target_longitude BETWEEN -180 AND 180)
    ),
    ADD CONSTRAINT ck_location_checks_review_status CHECK (
        review_status IS NULL OR review_status IN ('PENDING', 'APPROVED', 'REJECTED', 'OVERRIDDEN')
    );
CREATE INDEX IF NOT EXISTS ix_location_checks_visit_checked_desc
    ON metalift.location_checks (site_visit_id, checked_at DESC, id DESC);

ALTER TABLE metalift.reminder_outbox
    ADD COLUMN IF NOT EXISTS sent_at TIMESTAMPTZ;
ALTER TABLE metalift.reminder_outbox
    DROP CONSTRAINT IF EXISTS reminder_outbox_status_check;
ALTER TABLE metalift.reminder_outbox
    DROP CONSTRAINT IF EXISTS ck_reminder_outbox_status;
ALTER TABLE metalift.reminder_outbox
    DROP CONSTRAINT IF EXISTS ck_reminder_outbox_sent_at;
ALTER TABLE metalift.reminder_outbox
    ADD CONSTRAINT ck_reminder_outbox_status CHECK (status IN ('PENDING', 'SENT', 'SUPERSEDED')),
    ADD CONSTRAINT ck_reminder_outbox_sent_at CHECK (
        (status = 'SENT' AND sent_at IS NOT NULL)
        OR (status <> 'SENT' AND sent_at IS NULL)
    );

CREATE TABLE IF NOT EXISTS metalift.engineer_notifications (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    recipient_technician_id UUID NOT NULL
        REFERENCES metalift.user_accounts(id) ON DELETE CASCADE,
    kind VARCHAR(32) NOT NULL CHECK (kind IN (
        'PROJECT_ASSIGNED', 'VISIT_SCHEDULED', 'VISIT_REMINDER',
        'SCHEDULE_DECISION', 'LOCATION_REVIEW', 'SERVICE_REMINDER'
    )),
    message TEXT NOT NULL CHECK (length(btrim(message)) > 0),
    created_at TIMESTAMPTZ NOT NULL DEFAULT clock_timestamp(),
    sent_at TIMESTAMPTZ,
    read_at TIMESTAMPTZ,
    reference_type VARCHAR(32) CHECK (reference_type IS NULL OR reference_type IN (
        'PROJECT', 'VISIT_SCHEDULE', 'SITE_VISIT', 'SERVICE_SCHEDULE',
        'SCHEDULE_CHANGE_REQUEST'
    )),
    reference_id UUID,
    CONSTRAINT ck_engineer_notification_reference_pair CHECK (
        (reference_type IS NULL AND reference_id IS NULL)
        OR (reference_type IS NOT NULL AND reference_id IS NOT NULL)
    )
);
CREATE INDEX IF NOT EXISTS ix_engineer_notifications_recipient_created
    ON metalift.engineer_notifications (recipient_technician_id, created_at DESC, id DESC);
CREATE INDEX IF NOT EXISTS ix_engineer_notifications_recipient_unread
    ON metalift.engineer_notifications (recipient_technician_id, created_at DESC, id DESC)
    WHERE read_at IS NULL;
DO $$
BEGIN
    IF EXISTS (SELECT 1 FROM pg_roles WHERE rolname = 'metalift_app') THEN
        EXECUTE 'GRANT SELECT ON metalift.site_location_history TO metalift_app';
        EXECUTE 'GRANT INSERT ON metalift.site_location_history TO metalift_app';
        EXECUTE 'GRANT UPDATE (address, latitude, longitude, location_updated_at, location_updated_by) ON metalift.sites TO metalift_app';
        EXECUTE 'GRANT SELECT, INSERT, UPDATE ON metalift.engineer_notifications TO metalift_app';
        EXECUTE 'GRANT SELECT, INSERT, UPDATE ON metalift.location_checks TO metalift_app';
        EXECUTE 'GRANT SELECT, INSERT, UPDATE ON metalift.reminder_outbox TO metalift_app';
    END IF;
END;
$$;

COMMIT;
