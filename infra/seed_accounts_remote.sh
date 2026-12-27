#!/usr/bin/env bash

set -euo pipefail

ssh_target=${1:-dev3@100.86.86.86}
remote_project_dir=${2:-/home/dev3/deploy/metalift}
credential_file=${METALIFT_DEV3_PASSWORD_FILE:-$HOME/.config/metalift/dev3.sudo}

if [[ $# -gt 2 || -z $ssh_target || $ssh_target == -* || $ssh_target == *[[:space:]]* ]]; then
    printf 'Cách dùng: bash %s [ssh-target] [remote-project-dir]\n' "$0" >&2
    exit 2
fi
if [[ $remote_project_dir != /* || $remote_project_dir =~ [[:cntrl:]] ]]; then
    printf 'Thư mục triển khai phải là đường dẫn tuyệt đối hợp lệ.\n' >&2
    exit 2
fi
if [[ ! -r $credential_file ]]; then
    printf 'Không đọc được thông tin xác thực từ %s.\n' "$credential_file" >&2
    exit 2
fi
if ! command -v ssh >/dev/null 2>&1; then
    printf 'Không tìm thấy lệnh ssh trên máy này.\n' >&2
    exit 127
fi

askpass_dir=$(mktemp -d)
trap 'rm -rf "$askpass_dir"' EXIT
askpass_program=$askpass_dir/askpass
cat >"$askpass_program" <<'ASKPASS'
#!/bin/sh
cat "$METALIFT_DEV3_PASSWORD_FILE"
ASKPASS
chmod 700 "$askpass_program"
export METALIFT_DEV3_PASSWORD_FILE=$credential_file
export DISPLAY=:0
export SSH_ASKPASS=$askpass_program
export SSH_ASKPASS_REQUIRE=force

remote_quoted_dir=$(printf '%q' "$remote_project_dir")
remote_preflight="cd -- $remote_quoted_dir && sudo -S -p '' -v && test -f compose.yaml && sudo -n docker compose ps -a && sudo -n docker compose exec -T postgres pg_isready -U metalift_owner -d metalift && sudo -n docker compose exec -T server python -c \"import urllib.request; urllib.request.urlopen('http://127.0.0.1:8000/health/ready', timeout=5).close()\""
if ! ssh -T -o ConnectTimeout=10 -o NumberOfPasswordPrompts=1 "$ssh_target" "$remote_preflight" <"$credential_file"; then
    printf 'Không qua được kiểm tra SSH/sudo/Compose. Chưa có dữ liệu nào bị thay đổi.\n' >&2
    exit 1
fi

backup_name="metalift-seed-reset-$(date -u +%Y%m%dT%H%M%SZ).dump"
backup_dir=/home/dev3/backups/metalift
backup_path=$backup_dir/$backup_name
remote_backup="umask 077 && mkdir -p $(printf '%q' "$backup_dir") && chmod 700 $(printf '%q' "$backup_dir") && cd -- $remote_quoted_dir && sudo -S -p '' -v && sudo -n docker compose exec -T postgres pg_dump -U metalift_owner -Fc metalift > $(printf '%q' "$backup_path") && chmod 600 $(printf '%q' "$backup_path") && test -s $(printf '%q' "$backup_path")"

cat <<WARNING

NGUY HIỂM: bước tiếp theo sẽ xóa mọi dòng dữ liệu trong PostgreSQL database metalift,
bao gồm account, phiên đăng nhập và dữ liệu nghiệp vụ, sau đó tạo lại bốn account seed.
Schema/migration và media volume sẽ được giữ nguyên.
Backup sẽ được lưu tại dev3: $backup_path (thư mục 0700, file 0600).

WARNING
read -r -p 'Nhập chính xác RESET metalift để tiếp tục: ' confirmation
if [[ $confirmation != 'RESET metalift' ]]; then
    printf 'Đã hủy. Database chưa bị reset.\n'
    exit 0
fi

if ! ssh -T -o ConnectTimeout=10 -o NumberOfPasswordPrompts=1 "$ssh_target" "$remote_backup" <"$credential_file"; then
    printf 'Backup thất bại. Database chưa bị reset.\n' >&2
    exit 1
fi

remote_seed="cd -- $remote_quoted_dir && sudo -S -p '' docker compose exec -T postgres psql -X -v ON_ERROR_STOP=1 -U metalift_owner -d metalift"
if ! {
    cat "$credential_file"
    cat <<'SQL'
BEGIN;
DO $$
DECLARE table_list text;
BEGIN
    SELECT string_agg(format('%I.%I', schemaname, tablename), ', ')
    INTO table_list
    FROM pg_tables
    WHERE schemaname = 'metalift';
    IF table_list IS NOT NULL THEN
        EXECUTE 'TRUNCATE TABLE ' || table_list || ' RESTART IDENTITY CASCADE';
    END IF;
END $$;

INSERT INTO metalift.user_accounts
    (username, display_name, role, password_hash, is_active, admin_scope)
VALUES
    ('admin', 'Quản trị viên', 'ADMIN', '$argon2id$v=19$m=65536,t=3,p=4$Du2ehElSZdZBJn1BrjkU8A$FRyRczMM47939b4xlHNyMDklurcFR348oMOvJ37wdbA', TRUE, 'GLOBAL'),
    ('sale', 'Nhân viên Sale', 'SALE', '$argon2id$v=19$m=65536,t=3,p=4$Du2ehElSZdZBJn1BrjkU8A$FRyRczMM47939b4xlHNyMDklurcFR348oMOvJ37wdbA', TRUE, NULL),
    ('engineer', 'Nhân viên kỹ thuật', 'TECHNICIAN', '$argon2id$v=19$m=65536,t=3,p=4$Du2ehElSZdZBJn1BrjkU8A$FRyRczMM47939b4xlHNyMDklurcFR348oMOvJ37wdbA', TRUE, NULL),
    ('guest', 'Khách hàng', 'CUSTOMER', '$argon2id$v=19$m=65536,t=3,p=4$Du2ehElSZdZBJn1BrjkU8A$FRyRczMM47939b4xlHNyMDklurcFR348oMOvJ37wdbA', TRUE, NULL);

DO $$
BEGIN
    IF (SELECT count(*) FROM metalift.user_accounts) <> 4
       OR EXISTS (
           SELECT 1 FROM metalift.user_accounts
           WHERE NOT is_active OR password_hash NOT LIKE '$argon2id$%'
       ) THEN
        RAISE EXCEPTION 'Seed account verification failed';
    END IF;
END $$;
COMMIT;
SELECT username, role FROM metalift.user_accounts ORDER BY username;
SQL
} | ssh -T -o ConnectTimeout=10 -o NumberOfPasswordPrompts=1 "$ssh_target" "$remote_seed"; then
    printf 'Seed thất bại. Backup vẫn được giữ tại %s.\n' "$backup_path" >&2
    exit 1
fi

printf 'Seed hoàn tất. Backup: %s\n' "$backup_path"
