# SESSION_006 — local release-candidate inventory and rollout plan

All artifacts below are local candidates only. None was installed on Android, pushed to a registry, deployed to dev3, or released to users.

## Artifacts

| Artifact | Identity | SHA-256 / source identity | Status |
| --- | --- | --- | --- |
| QA Android APK | `com.metalift.metalift_mobile.qa`, 1.0.2/code 3, debug certificate SHA-256 `c6eebd815122428460498eb9b79bab368ec724ea283c44cecd8f4dcf49c7516f` | `0c59cde9a538d21f921d813b61bb1b04b0e0a8a0b27b4a131f1642a9140057e1` | Fresh local build; handoff awaits Project Owner install decision. |
| Production Android APK | `com.metalift.metalift_mobile`, 1.0.2/code 3, configured release certificate SHA-256 `f1ca577519b994d4e8f39b07ff32b71bb9a320ad0811ef768b4b9eb8cb99407c` | `6a6b57837d12a5de79785e4a4986066f2de3dd6ac179a6127a2519db2980fa77` | Fresh signed local candidate; not installed or approved. |
| Flutter Web production | `APP_ENV=production`, host `metalift.s2w.click` | `main.dart.js` size 4,362,840 bytes; SHA-256 `24cc9e82883d603a252aa82111ecc8734756424c842523a244aba8c89761a937` | Local build only; no browser deployment/runtime approval. |
| Backend image | `metalift-server:rc-20261229-ml-sup-006` | Image ID `sha256:a89eaf428720b9b50cf80d88576b9eb5c97cc374393f3c08ed77f083b5c796f0`; app tree SHA-256 `3b58c26d24e9e5c8e4a47c77d6ec630753ba885c1b68ac8044225a38e00bfd87` | Built locally; not pushed/deployed. |

No AAB was built because the repository/accepted distribution plan does not establish Play Store AAB as a required artifact. This remains a release-planning decision, not a product gate assertion.

## Local gates

- Flutter analyze: PASS.
- Flutter test: 48/48 PASS.
- Ruff check and format check: PASS; 393 files already formatted.
- mypy: PASS, 371 source files.
- pytest: 79 passed, 3 skipped.
- QA APK, release APK, production Web and versioned backend image builds: PASS.

## Migration inventory

The repository currently has 15 ordered SQL migration files from `20261224_employee_creation.sql` through `20270106_push_app_permissions.sql`, plus `infra/metalift_schema.sql` and `infra/001_app_role.sh`. Production preflight found no migration ledger and could not prove source-to-runtime or 20270106 execution provenance. Do not apply migrations as part of this candidate work.

## Deployment plan, only after explicit production authorization

1. Close the source/image traceability and credential review; confirm the approved source tree, image digest, migration state, and change window.
2. Verify a current PostgreSQL and media backup and perform restore testing in an isolated target. Production preflight found older manual archives but no MetaLift backup cadence or restore rehearsal.
3. Review migrations in order against live schema and compatibility. Obtain a separately approved migration plan; do not replay init scripts on an existing volume.
4. Publish a versioned backend image with immutable source revision metadata only after approval. Retain the known-good previous image tag and confirm schema-compatible rollback.
5. Deploy only the approved services, then validate internal/public health, role-scoped business behavior, logs, worker cadence, storage and TLS. Do not treat readiness alone as release acceptance.
6. Keep the production Android package and app data untouched until a separate approved release/install plan.

## Rollback plan, only after explicit production authorization

1. Stop the rollout decision and record the failed image/configuration and health/business evidence.
2. Restore the previous known-good versioned server and worker image tags only after checking compatibility with the current schema; do not point to `latest` without digest verification.
3. Restore DB/media only from a verified backup when the incident requires data recovery and a separately approved recovery decision exists. The old archives have not been restored in this session.
4. Validate DB connection, API ready/live, role access and worker behavior; record exact image digests before closing rollback.

No production deploy, migration, restart, credential rotation, backup restore or rollback occurred.

