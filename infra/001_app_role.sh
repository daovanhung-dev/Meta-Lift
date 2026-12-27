#!/bin/sh
set -eu

# Tạo role backend và cấp quyền đúng phạm vi các bảng ứng dụng đang dùng.
psql -v ON_ERROR_STOP=1 --username "$POSTGRES_USER" --dbname "$POSTGRES_DB" <<'SQL'
\getenv app_password METALIFT_DB_PASSWORD
SELECT format('CREATE ROLE metalift_app LOGIN PASSWORD %L', :'app_password')
WHERE NOT EXISTS (SELECT 1 FROM pg_roles WHERE rolname = 'metalift_app') \gexec
ALTER ROLE metalift_app PASSWORD :'app_password';
GRANT CONNECT ON DATABASE metalift TO metalift_app;
GRANT USAGE ON SCHEMA metalift TO metalift_app;
GRANT SELECT, INSERT, UPDATE ON metalift.chat_invites, metalift.chat_messages TO metalift_app;
GRANT SELECT, INSERT, UPDATE ON metalift.user_accounts TO metalift_app;
GRANT SELECT, INSERT, UPDATE, DELETE ON metalift.admin_managed_sales TO metalift_app;
GRANT SELECT, INSERT, UPDATE, DELETE ON metalift.login_attempts TO metalift_app;
GRANT SELECT, INSERT, UPDATE, DELETE ON metalift.auth_refresh_tokens TO metalift_app;
GRANT SELECT, INSERT, UPDATE, DELETE ON metalift.api_idempotency TO metalift_app;
GRANT SELECT, INSERT ON metalift.audit_events TO metalift_app;
GRANT SELECT ON metalift.leads, metalift.customer_insights, metalift.care_evaluations TO metalift_app;
GRANT SELECT, UPDATE ON metalift.contract_creation_requests TO metalift_app;
GRANT SELECT ON metalift.projects, metalift.sites TO metalift_app;
GRANT SELECT, INSERT, UPDATE ON metalift.engineer_notifications TO metalift_app;
GRANT SELECT, INSERT ON metalift.site_location_history TO metalift_app;
GRANT UPDATE (latitude, longitude, location_updated_at, location_updated_by) ON metalift.sites TO metalift_app;
GRANT INSERT ON metalift.sites TO metalift_app;
GRANT UPDATE (address, floor_count) ON metalift.sites TO metalift_app;
GRANT UPDATE (owner_full_name, owner_address, address_status, address_revision,
              address_note, completed_at) ON metalift.projects TO metalift_app;
GRANT SELECT, UPDATE ON metalift.project_requests TO metalift_app;
GRANT SELECT, INSERT, UPDATE ON metalift.technical_assignments TO metalift_app;
GRANT SELECT, INSERT, UPDATE ON metalift.visit_schedules TO metalift_app;
GRANT SELECT, INSERT, UPDATE ON metalift.schedule_change_requests TO metalift_app;
GRANT SELECT, UPDATE ON metalift.site_visits TO metalift_app;
GRANT SELECT ON metalift.location_checks, metalift.visit_feedback TO metalift_app;
GRANT INSERT ON metalift.visit_feedback TO metalift_app;
GRANT SELECT, INSERT, UPDATE ON metalift.admin_notifications TO metalift_app;
GRANT SELECT ON metalift.ai_review_findings TO metalift_app;
GRANT SELECT, UPDATE ON metalift.ai_instruction_requests TO metalift_app;
GRANT SELECT, INSERT ON metalift.admin_instructions TO metalift_app;
GRANT SELECT, INSERT, UPDATE ON metalift.ai_instruction_outbox TO metalift_app;
GRANT SELECT, INSERT, UPDATE ON metalift.reminder_series, metalift.reminder_outbox TO metalift_app;
GRANT SELECT, INSERT, UPDATE ON metalift.leads, metalift.lead_communications, metalift.lead_follow_ups, metalift.lead_follow_up_events TO metalift_app;
GRANT SELECT, INSERT, UPDATE ON metalift.customers, metalift.contracts, metalift.contract_signing_records, metalift.contract_signing_evidence, metalift.contract_status_history, metalift.project_customer_links TO metalift_app;
GRANT SELECT, INSERT, UPDATE ON metalift.site_conditions, metalift.site_condition_versions, metalift.construction_reports TO metalift_app;
GRANT SELECT, INSERT, UPDATE ON metalift.installation_checklist_templates, metalift.installation_template_milestones, metalift.installation_template_items, metalift.project_installation_template_assignments, metalift.installation_plans, metalift.installation_milestones, metalift.installation_checklist_items, metalift.installation_progress_updates TO metalift_app;
GRANT SELECT, INSERT, UPDATE ON metalift.service_plans, metalift.service_checkins TO metalift_app;
GRANT INSERT ON metalift.care_evaluations, metalift.customer_insights, metalift.ai_review_findings, metalift.ai_instruction_requests TO metalift_app;
GRANT SELECT, INSERT, UPDATE ON metalift.service_schedules, metalift.service_schedule_events, metalift.service_records, metalift.service_reminder_outbox TO metalift_app;
GRANT SELECT, INSERT, UPDATE ON metalift.technical_contacts, metalift.handover_supports TO metalift_app;
GRANT SELECT, INSERT, UPDATE ON metalift.ai_instruction_executions, metalift.ai_instruction_execution_attempts TO metalift_app;
GRANT SELECT, INSERT, UPDATE ON metalift.guest_notifications TO metalift_app;
GRANT SELECT, INSERT, UPDATE ON metalift.sale_analysis_operations, metalift.sale_analysis_outbox TO metalift_app;
GRANT SELECT, INSERT ON metalift.media_assets TO metalift_app;
GRANT SELECT, INSERT, UPDATE ON metalift.staff_responsibilities,
    metalift.staff_responsibility_events, metalift.site_workflows,
    metalift.site_workflow_assignments, metalift.site_workflow_steps,
    metalift.site_workflow_forms, metalift.site_workflow_events,
    metalift.site_workflow_notices, metalift.site_workflow_issues,
    metalift.site_workflow_deliveries, metalift.site_workflow_evidence,
    metalift.contract_payment_receipts, metalift.service_maintenance_templates,
    metalift.site_workflow_tasks TO metalift_app;
GRANT SELECT ON metalift.site_workflow_legacy_snapshots TO metalift_app;
GRANT SELECT, INSERT ON metalift.service_schedule_change_history TO metalift_app;
GRANT UPDATE (total_amount) ON metalift.contracts TO metalift_app;
GRANT UPDATE (interval_months) ON metalift.service_plans TO metalift_app;
GRANT UPDATE (template_id, homeowner_name, homeowner_signature_ref,
              technician_signature_ref, photos, next_scheduled_at)
    ON metalift.service_records TO metalift_app;
GRANT SELECT, INSERT, UPDATE ON metalift.sale_notifications TO metalift_app;
GRANT INSERT ON metalift.contract_creation_requests TO metalift_app;
GRANT INSERT ON metalift.project_requests, metalift.projects TO metalift_app;
GRANT UPDATE (stage, customer_id) ON metalift.projects TO metalift_app;
GRANT INSERT ON metalift.site_visits, metalift.location_checks TO metalift_app;
GRANT UPDATE (communication_id) ON metalift.care_evaluations, metalift.customer_insights TO metalift_app;
GRANT UPDATE (customer_id) ON metalift.projects TO metalift_app;
SQL
