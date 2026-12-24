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
GRANT SELECT, INSERT, UPDATE ON metalift.user_accounts TO metalift_app;
GRANT SELECT, INSERT, UPDATE, DELETE ON metalift.admin_managed_sales TO metalift_app;
GRANT SELECT, INSERT, UPDATE, DELETE ON metalift.login_attempts TO metalift_app;
GRANT SELECT, INSERT, UPDATE, DELETE ON metalift.auth_refresh_tokens TO metalift_app;
GRANT SELECT, INSERT, UPDATE, DELETE ON metalift.api_idempotency TO metalift_app;
GRANT INSERT ON metalift.audit_events TO metalift_app;
GRANT SELECT ON metalift.leads, metalift.customer_insights, metalift.care_evaluations TO metalift_app;
GRANT SELECT, UPDATE ON metalift.contract_creation_requests TO metalift_app;
GRANT SELECT ON metalift.projects, metalift.sites TO metalift_app;
GRANT SELECT, UPDATE ON metalift.project_requests TO metalift_app;
GRANT SELECT, INSERT, UPDATE ON metalift.technical_assignments TO metalift_app;
GRANT SELECT, INSERT, UPDATE ON metalift.visit_schedules TO metalift_app;
GRANT SELECT, UPDATE ON metalift.schedule_change_requests TO metalift_app;
GRANT SELECT, UPDATE ON metalift.site_visits TO metalift_app;
GRANT SELECT ON metalift.location_checks, metalift.visit_feedback TO metalift_app;
GRANT SELECT, INSERT, UPDATE ON metalift.admin_notifications TO metalift_app;
GRANT SELECT ON metalift.ai_review_findings TO metalift_app;
GRANT SELECT, UPDATE ON metalift.ai_instruction_requests TO metalift_app;
GRANT SELECT, INSERT ON metalift.admin_instructions TO metalift_app;
GRANT SELECT, INSERT, UPDATE ON metalift.ai_instruction_outbox TO metalift_app;
GRANT SELECT, INSERT, UPDATE ON metalift.reminder_series, metalift.reminder_outbox TO metalift_app;
SQL
