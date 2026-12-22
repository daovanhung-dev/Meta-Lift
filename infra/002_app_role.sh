#!/bin/sh
set -eu

# Role ứng dụng chỉ có quyền cần thiết cho API đăng nhập và CLI tạo tài khoản.
psql -v ON_ERROR_STOP=1 --username "$POSTGRES_USER" --dbname "$POSTGRES_DB" <<'SQL'
\getenv app_password METALIFT_DB_PASSWORD
SELECT format('CREATE ROLE metalift_app LOGIN PASSWORD %L', :'app_password')
WHERE NOT EXISTS (SELECT 1 FROM pg_roles WHERE rolname = 'metalift_app') \gexec
ALTER ROLE metalift_app PASSWORD :'app_password';
GRANT CONNECT ON DATABASE metalift TO metalift_app;
GRANT USAGE ON SCHEMA metalift TO metalift_app;
GRANT SELECT, INSERT, UPDATE ON metalift.user_accounts TO metalift_app;
GRANT SELECT, INSERT, UPDATE, DELETE ON metalift.login_attempts TO metalift_app;
SQL
