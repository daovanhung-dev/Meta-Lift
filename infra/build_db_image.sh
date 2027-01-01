#!/usr/bin/env bash
set -euo pipefail

# Build Docker image PostgreSQL Meta Lift (metalift-db) kèm tài khoản Admin đầu tiên.
# Mật khẩu nhập ẩn, được băm Argon2id trước khi truyền qua Docker BuildKit secret
# để tuyệt đối không lưu dạng rõ và không lộ trong docker history.
#
# Cách dùng:
#   bash infra/build_db_image.sh [TAG=1.0.0]

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
REPO_ROOT="$(cd "${SCRIPT_DIR}/.." && pwd)"
TAG="${1:-${TAG:-1.0.0}}"

if ! command -v docker >/dev/null 2>&1; then
  echo "Lỗi: không tìm thấy lệnh docker." >&2
  exit 127
fi

read_input() {
  local prompt="$1"
  local value=""
  if [ -t 0 ]; then
    IFS= read -r -p "${prompt}" value
  else
    IFS= read -r value
  fi
  printf '%s' "${value}"
}

read_secret() {
  local prompt="$1"
  local value=""
  if [ -t 0 ]; then
    IFS= read -r -s -p "${prompt}" value
    printf '\n' >&2
  else
    IFS= read -r value
  fi
  printf '%s' "${value}"
}

raw_username="$(read_input 'Tài khoản Admin [admin]: ')"
raw_username="${raw_username:-admin}"

# Chuẩn hóa và xác thực username theo đúng rule backend (normalize_identifier).
username="$(printf '%s' "${raw_username}" | tr '[:upper:]' '[:lower:]' | xargs)"
if [[ ! "${username}" =~ ^[a-z][a-z0-9_.-]{0,99}$ ]]; then
  echo "Lỗi: Username Admin không hợp lệ (bắt đầu bằng chữ cái, chỉ gồm a-z, 0-9, _, ., -)." >&2
  exit 2
fi

raw_display_name="$(read_input 'Tên hiển thị Admin [Admin]: ')"
display_name="${raw_display_name:-Admin}"
if [[ -z "${display_name//[[:space:]]/}" ]] || [[ "${display_name}" =~ [[:cntrl:]] ]]; then
  echo "Lỗi: Tên hiển thị Admin không hợp lệ." >&2
  exit 2
fi

password="$(read_secret 'Mật khẩu Admin (tối thiểu 10 ký tự): ')"
password_confirm="$(read_secret 'Xác nhận mật khẩu Admin: ')"

if [ "${#password}" -lt 10 ] || [ "${#password}" -gt 1024 ]; then
  echo "Lỗi: Mật khẩu Admin cần dài từ 10 đến 1024 ký tự." >&2
  exit 2
fi
if [ "${password}" != "${password_confirm}" ]; then
  echo "Lỗi: Hai lần nhập mật khẩu không khớp." >&2
  exit 2
fi

# Băm Argon2id trực tiếp qua module bảo mật của backend (truyền mật khẩu qua stdin).
hash_password_argon2() {
  local py_snippet='import sys
from app.core.security.password import hash_password
pw = sys.stdin.read()
print(hash_password(pw), end="")'
  if command -v uv >/dev/null 2>&1 && [ -d "${REPO_ROOT}/backend" ]; then
    printf '%s' "${password}" | uv run --directory "${REPO_ROOT}/backend" python -c "${py_snippet}"
    return 0
  fi
  if docker image inspect "metalift-backend:${TAG}" >/dev/null 2>&1; then
    printf '%s' "${password}" | docker run --rm -i "metalift-backend:${TAG}" python -c "${py_snippet}"
    return 0
  fi
  if docker image inspect "metalift-backend:latest" >/dev/null 2>&1; then
    printf '%s' "${password}" | docker run --rm -i "metalift-backend:latest" python -c "${py_snippet}"
    return 0
  fi
  echo "Lỗi: cần cài uv (với thư mục backend/) hoặc build trước image metalift-backend để băm Argon2id." >&2
  return 1
}

echo ">>> Đang băm mật khẩu Admin bằng Argon2id..."
password_hash="$(hash_password_argon2)"
unset password password_confirm

if [[ "${password_hash}" != \$argon2id\$* ]]; then
  echo "Lỗi: Không tạo được hash Argon2id hợp lệ." >&2
  exit 1
fi

tmp_sql="$(mktemp)"
chmod 600 "${tmp_sql}"
trap 'rm -f "${tmp_sql}"' EXIT

# Escape dấu nháy đơn trong SQL để an toàn tuyệt đối.
sql_escape() {
  printf '%s' "$1" | sed "s/'/''/g"
}

escaped_user="$(sql_escape "${username}")"
escaped_name="$(sql_escape "${display_name}")"
escaped_hash="$(sql_escape "${password_hash}")"

cat > "${tmp_sql}" <<SQL
-- Tạo tài khoản Admin đầu tiên (chỉ chạy khi volume PostgreSQL khởi tạo mới).
INSERT INTO metalift.user_accounts
    (username, phone, display_name, role, password_hash, is_active, admin_scope)
SELECT '${escaped_user}', NULL, '${escaped_name}', 'ADMIN', '${escaped_hash}', TRUE, 'GLOBAL'
WHERE NOT EXISTS (
    SELECT 1 FROM metalift.user_accounts WHERE lower(username) = '${escaped_user}'
);
SQL

bust_id="$(date +%s)-$$"
echo ">>> Đang build image metalift-db:${TAG} (và metalift-db:latest) cho Admin '${username}'..."
DOCKER_BUILDKIT=1 docker build \
  --build-arg "ADMIN_SEED_BUST=${bust_id}" \
  --secret "id=admin_seed_sql,src=${tmp_sql}" \
  -t "metalift-db:${TAG}" \
  -t "metalift-db:latest" \
  "${SCRIPT_DIR}"

echo ">>> Hoàn tất build metalift-db:${TAG} với tài khoản Admin mặc định '${username}' (scope GLOBAL)."
