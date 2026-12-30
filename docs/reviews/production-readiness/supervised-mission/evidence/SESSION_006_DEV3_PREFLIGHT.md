# SESSION_006 — dev3 read-only preflight

Checked 2026-12-29 09:44–09:47 Asia/Ho_Chi_Minh under ML-SUP-006. The directive permits read-only inspection only. No deployment, migration, restart, credential change, database write, or production clock change was performed.

## Access and health

- SSH password authentication and sudo succeeded. Host: `dev3server`.
- `docker` and `nginx`: active.
- Internal `http://127.0.0.1:8000/health/ready`: HTTP 200, ready.
- Public `https://metalift.s2w.click/health/live` and `/health/ready`: HTTP 200.
- Filesystem `/`: 54 GiB total, 27 GiB used, 24 GiB available, 53% used.

## Deployment and containers

- Deployment path is `/home/dev3/deploy/metalift`; it is not a Git checkout. Running source commit cannot be identified from that directory.
- The running `metalift-server:latest` image is `sha256:d92f653362e14fee089367c594f0f9da44478e82f568e41f3fb04bb739e72b49`. Its OCI revision/version/source labels are empty, so it cannot be mapped to a commit or version label.
- Server and worker use that same image. PostgreSQL uses `postgres:17`, image ID `sha256:1b1eb5b6a5814539681da4115da7c68dba070af277f94e0a771b05d3b2ff4b3a`.
- Server and PostgreSQL are `running/healthy`; worker is running but has no container health check. All have restart policy `unless-stopped`, restart count 0, and started around 2026-12-29 02:35 UTC.
- App and database host ports bind to loopback (`127.0.0.1:8000` and `127.0.0.1:5433`). Nginx is the public reverse proxy.
- Image inventory has the current `latest` image plus older named rollback/pre-release tags. A rollback tag exists, but no rollback rehearsal or version-to-source proof was performed.

## Database and migration provenance

- PostgreSQL is 17.12 and reports `pg_is_in_recovery() = false`.
- `metalift_app` is not superuser and has no CREATEDB, CREATEROLE or BYPASSRLS. `metalift_owner` is the privileged owner role.
- Core and workflow schemas/tables are present. The push permission postconditions from local migration `20270106_push_app_permissions.sql` all currently evaluate true: SELECT/INSERT/UPDATE/DELETE on `metalift.push_devices`; SELECT/INSERT/UPDATE on `metalift.push_delivery_outbox`; USAGE/SELECT on its sequence.
- Repository migration history is represented as ordered SQL files, with no migration ledger found in source. The running PostgreSQL container's recorded init-script mounts include `014_app_role.sh` but no `015_push_app_permissions.sql`. The effective grants exist, but execution provenance for that migration is not established.
- No SQL was executed other than read-only catalog and privilege queries.

## Nginx, TLS and secrets

- `nginx -t` passes. The MetaLift server block listens on 80/443, redirects HTTP to HTTPS, and proxies HTTPS requests to `http://127.0.0.1:8000`.
- Public certificate is Let's Encrypt for `metalift.s2w.click`; TLS certificate verification succeeded. Validity is 2026-12-22 through 2027-03-22. Config permits TLS 1.2 and 1.3.
- Deployment `.env` is owned by `dev3`, mode `0600`; only file metadata was inspected. During the first SSH authentication probe, the local dev3 credential was echoed into this conversation's tool output. The value is omitted from this saved evidence. Later read-only probes disabled terminal echo and redacted the credential. No credential change was made because ML-SUP-006 requires separate approval. This exposure must be reviewed before another dev3 credential use.

## Worker, storage, backup and monitoring

- Compose services are `postgres`, `server`, and `worker`. Worker is running the maintenance module. `OLLAMA_URL` is configured by name; AI inference/retry behavior was not exercised in this production read-only preflight.
- `FCM_SERVICE_ACCOUNT_JSON` is empty in the worker; no push delivery is configured or claimed.
- PostgreSQL data and media use named Docker volumes `metalift_postgres_data` and `metalift_media_data`.
- Existing manual backup archives are under `/home/dev3/backups/metalift`. The 2026-12-26 PostgreSQL dump was readable by `pg_restore -l` with 934 listed entries; its media archive listed 3 entries. The archive and parent directory are mode `0600` and `0700`. No restore was attempted.
- A separate older backup directory has mode `0775` and a database dump mode `0664`, but its ancestor `/home/dev3/backups/metalift` is mode `0700`. No permission was changed.
- No Metalift backup timer/cron or Prometheus/Grafana/Sentry/Loki/OTel-style service was found in the inspected timer/service inventory. OS package backup timers exist; they are not MetaLift database/media backups.
- The last 24-hour container log sample contained 427 lines and zero lines matching error/critical/exception/traceback terms. This is a text count only, not a monitoring or SLO proof.

## Preflight disposition

`PARTIAL`. Live health, TLS, loopback service binds, least-privilege app role, volumes, available manual archives and rollback image tags were observed. Deployment-to-source traceability, migration execution history, tested restore, recent/automated MetaLift backup, monitoring/error tracking, scheduler execution, FCM delivery and rollback rehearsal remain `INCOMPLETE`.

