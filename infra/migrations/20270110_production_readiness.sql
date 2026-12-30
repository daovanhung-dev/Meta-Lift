BEGIN;

ALTER TABLE metalift.leads
    ADD COLUMN IF NOT EXISTS care_status VARCHAR(24) NOT NULL DEFAULT 'NEW';

ALTER TABLE metalift.leads DROP CONSTRAINT IF EXISTS ck_leads_care_status;
ALTER TABLE metalift.leads
    ADD CONSTRAINT ck_leads_care_status
        CHECK (care_status IN ('NEW', 'CARING', 'AGREED_TO_SIGN', 'SIGNED', 'NOT_INTERESTED'));

UPDATE metalift.leads l
SET care_status = 'SIGNED'
WHERE care_status = 'NEW'
  AND EXISTS (
      SELECT 1 FROM metalift.contracts c
      WHERE c.lead_id = l.id AND c.status = 'SIGNED'
  );

UPDATE metalift.leads l
SET care_status = 'CARING'
WHERE care_status = 'NEW'
  AND EXISTS (
      SELECT 1 FROM metalift.lead_communications lc
      WHERE lc.lead_id = l.id
  );

DO $$
BEGIN
    IF EXISTS (SELECT 1 FROM pg_roles WHERE rolname = 'metalift_app') THEN
        EXECUTE 'GRANT SELECT, INSERT, UPDATE ON metalift.leads, metalift.lead_follow_ups, metalift.lead_follow_up_events TO metalift_app';
        EXECUTE 'GRANT SELECT, INSERT, UPDATE ON metalift.installation_checklist_templates, metalift.installation_template_milestones, metalift.installation_template_items, metalift.project_installation_template_assignments, metalift.installation_plans, metalift.installation_milestones, metalift.installation_checklist_items, metalift.installation_progress_updates TO metalift_app';
    END IF;
END $$;

COMMIT;
