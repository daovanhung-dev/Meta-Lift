BEGIN;
ALTER TABLE metalift.lead_follow_ups ADD COLUMN IF NOT EXISTS notified_at timestamptz;
ALTER TABLE metalift.sale_analysis_outbox ADD COLUMN IF NOT EXISTS next_attempt_at timestamptz NOT NULL DEFAULT now();
ALTER TABLE metalift.admin_notifications DROP CONSTRAINT IF EXISTS admin_notifications_kind_check;
ALTER TABLE metalift.admin_notifications ADD CONSTRAINT admin_notifications_kind_check
 CHECK(kind IN ('CONTRACT_REQUEST','PROJECT_REQUEST','SCHEDULE_CHANGE_REQUEST','LOCATION_REVIEW',
 'AI_FINDING','AI_INSTRUCTION_REQUEST','SERVICE_OVERDUE'));
CREATE TABLE IF NOT EXISTS metalift.service_plans (
 site_id uuid PRIMARY KEY REFERENCES metalift.sites(id),
 technician_id uuid NOT NULL REFERENCES metalift.user_accounts(id),
 admin_id uuid NOT NULL REFERENCES metalift.user_accounts(id),
 interval_days integer NOT NULL CHECK(interval_days BETWEEN 1 AND 88)
);
CREATE TABLE IF NOT EXISTS metalift.service_checkins (
 schedule_id uuid PRIMARY KEY REFERENCES metalift.service_schedules(id),
 technician_id uuid NOT NULL REFERENCES metalift.user_accounts(id),
 latitude double precision,longitude double precision,accuracy double precision,
 distance double precision,reason text,photo bytea,
 status text NOT NULL CHECK(status IN ('APPROVED','PENDING','REJECTED')),
 checked_at timestamptz NOT NULL DEFAULT now(),
 reviewed_by uuid REFERENCES metalift.user_accounts(id), reviewed_at timestamptz
);
CREATE UNIQUE INDEX IF NOT EXISTS ux_maintenance_open_site ON metalift.service_schedules(site_id)
 WHERE service_kind='MAINTENANCE' AND status='SCHEDULED';
DO $$
BEGIN
 IF EXISTS (SELECT 1 FROM pg_roles WHERE rolname='metalift_app') THEN
  GRANT SELECT,INSERT,UPDATE ON metalift.service_plans,metalift.service_checkins TO metalift_app;
  GRANT INSERT ON metalift.care_evaluations,metalift.customer_insights,
    metalift.ai_review_findings,metalift.ai_instruction_requests TO metalift_app;
 END IF;
END $$;
COMMIT;
