BEGIN;
ALTER TABLE metalift.sale_notifications DROP CONSTRAINT IF EXISTS sale_notifications_kind_check;
ALTER TABLE metalift.sale_notifications ADD CONSTRAINT sale_notifications_kind_check
 CHECK (kind IN ('CARE_INSIGHT','CONTRACT_REQUEST_DECISION','INITIAL_SURVEY_SCHEDULED',
 'LEAD_ASSIGNED','FOLLOW_UP','ADDRESS_CHANGE'));
ALTER TABLE metalift.user_accounts ADD COLUMN IF NOT EXISTS first_login_pending boolean NOT NULL DEFAULT false;
ALTER TABLE metalift.projects ADD COLUMN IF NOT EXISTS address_status text NOT NULL DEFAULT 'LEGACY'
 CHECK (address_status IN ('LEGACY','PENDING','CONFIRMED','CHANGES_REQUESTED'));
ALTER TABLE metalift.projects ADD COLUMN IF NOT EXISTS address_note text;
ALTER TABLE metalift.projects ADD COLUMN IF NOT EXISTS address_revision integer NOT NULL DEFAULT 0;
ALTER TABLE metalift.project_customer_links ADD COLUMN IF NOT EXISTS link_source text NOT NULL DEFAULT 'LEGACY';
ALTER TABLE metalift.project_customer_links ALTER COLUMN verified_at DROP NOT NULL;
ALTER TABLE metalift.sites ADD COLUMN IF NOT EXISTS floor_count integer CHECK (floor_count BETWEEN 1 AND 100);
ALTER TABLE metalift.projects ADD COLUMN IF NOT EXISTS completed_at timestamptz;
DO $$
BEGIN
 IF EXISTS (SELECT 1 FROM pg_roles WHERE rolname='metalift_app') THEN
  GRANT INSERT ON metalift.sites TO metalift_app;
  GRANT UPDATE (address, floor_count) ON metalift.sites TO metalift_app;
  GRANT UPDATE (owner_full_name, owner_address, address_status, address_revision,
                address_note, completed_at) ON metalift.projects TO metalift_app;
 END IF;
END $$;
COMMIT;
