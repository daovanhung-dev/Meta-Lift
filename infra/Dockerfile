# syntax=docker/dockerfile:1.7
FROM postgres:17

LABEL org.opencontainers.image.title="metalift-db" \
      org.opencontainers.image.description="PostgreSQL 17 with Meta Lift schema, role bootstrap and migrations"

COPY metalift_schema.sql /docker-entrypoint-initdb.d/000_schema.sql
COPY migrations/20261224_employee_creation.sql /docker-entrypoint-initdb.d/001_employee_creation.sql
COPY migrations/20261225_admin_api_workflows.sql /docker-entrypoint-initdb.d/002_admin_api_workflows.sql
COPY migrations/20261226_admin_api_audit_and_read_support.sql /docker-entrypoint-initdb.d/003_admin_api_audit_and_read_support.sql
COPY migrations/20261227_admin_domain_sources.sql /docker-entrypoint-initdb.d/004_admin_domain_sources.sql
COPY migrations/20261228_guest_apis.sql /docker-entrypoint-initdb.d/005_guest_apis.sql
COPY migrations/20261229_sale_apis.sql /docker-entrypoint-initdb.d/006_sale_apis.sql
COPY migrations/20261230_engineer_read_apis.sql /docker-entrypoint-initdb.d/007_engineer_read_apis.sql
COPY migrations/20261231_admin_lead_intake.sql /docker-entrypoint-initdb.d/008_admin_lead_intake.sql
COPY migrations/20270101_workflow.sql /docker-entrypoint-initdb.d/009_workflow.sql
COPY migrations/20270102_chat.sql /docker-entrypoint-initdb.d/010_chat.sql
COPY migrations/20270103_service.sql /docker-entrypoint-initdb.d/011_service.sql
COPY migrations/20261231_android_push.sql /docker-entrypoint-initdb.d/012_android_push.sql
COPY migrations/20270104_qt_kt_site_workflow.sql /docker-entrypoint-initdb.d/012_qt_kt_site_workflow.sql
COPY migrations/20270105_qt_kt_internal_tasks.sql /docker-entrypoint-initdb.d/013_qt_kt_internal_tasks.sql
COPY 001_app_role.sh /docker-entrypoint-initdb.d/014_app_role.sh
COPY migrations/20270106_push_app_permissions.sql /docker-entrypoint-initdb.d/015_push_app_permissions.sql
COPY migrations/20270107_commercial_automation.sql /docker-entrypoint-initdb.d/016_commercial_automation.sql
COPY migrations/20270108_commercial_worker_recovery.sql /docker-entrypoint-initdb.d/017_commercial_worker_recovery.sql
COPY migrations/20270109_service_feedback.sql /docker-entrypoint-initdb.d/018_service_feedback.sql
COPY migrations/20270110_production_readiness.sql /docker-entrypoint-initdb.d/019_production_readiness.sql
COPY migrations/20270111_production_release_readiness.sql /docker-entrypoint-initdb.d/020_production_release_readiness.sql
COPY migrations/20270112_admin_ai_chat.sql /docker-entrypoint-initdb.d/021_admin_ai_chat.sql
COPY migrations/20270113_ai_chat_experience.sql /docker-entrypoint-initdb.d/021b_ai_chat_experience.sql

COPY migrations /opt/metalift/migrations
COPY apply_migrations.sh /opt/metalift/apply_migrations.sh

ARG ADMIN_SEED_BUST=none
RUN --mount=type=secret,id=admin_seed_sql,required=false \
    sh -c 'chmod +x /docker-entrypoint-initdb.d/014_app_role.sh /opt/metalift/apply_migrations.sh && \
           rm -f /docker-entrypoint-initdb.d/022_seed_admin.sql && \
           if [ -s /run/secrets/admin_seed_sql ]; then \
               install -m 644 /run/secrets/admin_seed_sql /docker-entrypoint-initdb.d/022_seed_admin.sql; \
           fi'

HEALTHCHECK --interval=5s --timeout=5s --retries=12 \
    CMD pg_isready -h 127.0.0.1 -U "${POSTGRES_USER:-metalift_owner}" -d "${POSTGRES_DB:-metalift}"
