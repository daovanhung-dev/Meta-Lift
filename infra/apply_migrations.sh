#!/usr/bin/env bash
set -euo pipefail

# Áp dụng tuần tự các file migration vào volume PostgreSQL hiện hữu bằng tài khoản quản trị
# và ghi nhận lịch sử/checksum vào bảng metalift.schema_migrations.
# Cách dùng: bash infra/apply_migrations.sh [compose_service=postgres] [db_user=metalift_owner] [db_name=metalift]

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
REPO_ROOT="$(cd "${SCRIPT_DIR}/.." && pwd)"
MIGRATIONS_DIR="${SCRIPT_DIR}/migrations"
SERVICE="${1:-postgres}"
DB_USER="${2:-metalift_owner}"
DB_NAME="${3:-metalift}"

COMPOSE_CMD=(docker compose)
if ! docker compose version >/dev/null 2>&1; then
  echo "Không tìm thấy docker compose." >&2
  exit 1
fi
if [ -n "${DOCKER_SUDO:-}" ]; then
  COMPOSE_CMD=(sudo docker compose)
fi

cd "${REPO_ROOT}"

# Đảm bảo bảng lịch sử migration tồn tại trước khi ghi nhận bất kỳ migration nào.
"${COMPOSE_CMD[@]}" exec -T "${SERVICE}" psql -v ON_ERROR_STOP=1 -U "${DB_USER}" -d "${DB_NAME}" <<'SQL'
CREATE SCHEMA IF NOT EXISTS metalift;
CREATE TABLE IF NOT EXISTS metalift.schema_migrations (
    filename TEXT PRIMARY KEY,
    checksum CHAR(64) NOT NULL CHECK (checksum ~ '^[0-9a-f]{64}$'),
    applied_at TIMESTAMPTZ NOT NULL DEFAULT clock_timestamp()
);
SQL

# Đúng thứ tự phụ thuộc như trong compose.yaml.
MIGRATIONS=(
  "20261224_employee_creation.sql"
  "20261225_admin_api_workflows.sql"
  "20261226_admin_api_audit_and_read_support.sql"
  "20261227_admin_domain_sources.sql"
  "20261228_guest_apis.sql"
  "20261229_sale_apis.sql"
  "20261230_engineer_read_apis.sql"
  "20261231_admin_lead_intake.sql"
  "20270101_workflow.sql"
  "20270102_chat.sql"
  "20270103_service.sql"
  "20261231_android_push.sql"
  "20270104_qt_kt_site_workflow.sql"
  "20270105_qt_kt_internal_tasks.sql"
  "20270106_push_app_permissions.sql"
  "20270107_commercial_automation.sql"
  "20270108_commercial_worker_recovery.sql"
  "20270109_service_feedback.sql"
  "20270110_production_readiness.sql"
  "20270111_production_release_readiness.sql"
  "20270112_admin_ai_chat.sql"
  "20270113_ai_chat_experience.sql"
)

for filename in "${MIGRATIONS[@]}"; do
  filepath="${MIGRATIONS_DIR}/${filename}"
  if [ ! -f "${filepath}" ]; then
    echo "Thiếu file migration: ${filepath}" >&2
    exit 1
  fi
  checksum="$(sha256sum "${filepath}" | awk '{print $1}')"
  recorded="$("${COMPOSE_CMD[@]}" exec -T "${SERVICE}" psql -tAq -U "${DB_USER}" -d "${DB_NAME}" \
    -v fname="${filename}" <<'SQL'
SELECT checksum FROM metalift.schema_migrations WHERE filename = :'fname';
SQL
)"
  if [ "${recorded}" = "${checksum}" ]; then
    echo "=== Skipping already applied ${filename} (${checksum:0:12})"
    continue
  fi
  if [ -n "${recorded}" ] && [ "${ALLOW_CHECKSUM_UPDATE:-0}" != "1" ]; then
    echo "Checksum thay đổi cho ${filename} (recorded=${recorded:0:12}, current=${checksum:0:12}). Dừng an toàn." >&2
    exit 1
  fi
  echo ">>> Applying ${filename} (${checksum:0:12})..."
  "${COMPOSE_CMD[@]}" exec -T "${SERVICE}" psql -v ON_ERROR_STOP=1 -U "${DB_USER}" -d "${DB_NAME}" < "${filepath}"
  "${COMPOSE_CMD[@]}" exec -T "${SERVICE}" psql -v ON_ERROR_STOP=1 -U "${DB_USER}" -d "${DB_NAME}" \
    -v fname="${filename}" -v fsum="${checksum}" <<'SQL'
INSERT INTO metalift.schema_migrations (filename, checksum)
VALUES (:'fname', :'fsum')
ON CONFLICT (filename) DO UPDATE
SET checksum = EXCLUDED.checksum,
    applied_at = clock_timestamp()
WHERE metalift.schema_migrations.checksum <> EXCLUDED.checksum;
SQL
done

echo "Hoàn tất áp dụng ${#MIGRATIONS[@]} migration."
