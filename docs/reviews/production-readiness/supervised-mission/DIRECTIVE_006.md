# ML-SUP-006 — Complete Remaining Workflows & Prepare Release Candidate

Received 2026-12-29 in the dedicated ChatGPT Android Supervisor conversation. Execution continues from the last verified Session 005 business state. Session 005 and Phase 04 are `PARTIAL_ACCEPTED`; dev3 connectivity is `PASS_REPORTED`; Android E2E is `BLOCKED`; release is `NOT_READY` and Supervisor approval is `FALSE`.

## Task 06.01 — Complete remaining work

Read the Session 005 report and continue from its last verified business step. Cover Admin technician assignment, Technician project receipt through Web UI/API, applicable GLASS and MASONRY workflows, QT-KT-01 steps and applicable BM-01 through BM-11 forms, two-month maintenance cadence and idempotent scheduling, chat send/receive/authorization, AI inference/retry/timeout/fallback, and RBAC allow/deny. Do not repeat evidence already valid for the same source version unless an affecting change occurred. Work on independent tasks when a blocker occurs.

## Task 06.02 — Read-only production preflight on dev3

Inspect deployment version and image, Docker containers/health/restart policy, PostgreSQL migrations/privileges/connections, Nginx and HTTPS reverse proxy, TLS certificate validity, secret-management mechanism without revealing values, worker/scheduler/AI/notification, storage volumes/persistence, existing backup, monitoring/logging/error tracking, and rollback capability.

This task is read-only. Do not deploy source to dev3, run production migrations, restart services, or rotate production credentials without separate approval.

## Task 06.03 — Prepare Android owner handoff

Prepare a QA APK only if application ID and signing identity are verified, with SHA-256, version name/code, safe install/recovery instructions requiring Project Owner confirmation, a real-device E2E script, and a list of Android-only checks. Do not attempt another install through alternate methods or bypass Android protection. Do not promise preservation of old app data while package/data state is unverified.

## Task 06.04 — Prepare a local release candidate

Build local artifacts using verified official configuration: signed release APK if signing is valid, AAB if planned, production Flutter Web, and a versioned backend image. Produce the migration list, release notes, deployment plan, and rollback plan. If a valid production signing key is unavailable, mark `HUMAN_REQUIRED` and do not create a replacement signing identity. Successful builds are release candidates, not approved releases.

## Task 06.05 — Full regression

Run all applicable quality gates when implementation groups are complete. Update the original 526-case test matrix without deleting cases; explain any count changes and scope.

## Execution policy and output

Luna may continue the full QA fix/build/test loop without requesting a new directive after each feature. Ask for a decision only for unresolved business rules, production operations, severe security issues, or actions requiring the Project Owner. Do not self-approve release.

Keep Supervisor review and directive, execution checkpoint, test matrix, bug tracker, production status, and next session report under the supervised mission directory. The next report must include the remaining Session 005 evidence summary and classify work as:

- `COMPLETED`: verified on the final applicable build.
- `HUMAN_REQUIRED`: specific action requires a human.
- `INCOMPLETE`: not run, unsupported, failing, or otherwise blocked.

## Acceptance checklist (15 items)

The Supervisor response showed `Session 006 Checklist: 0/15` but did not enumerate those rows. The following is Luna's tracking map derived from the explicit task scope, not a verbatim expansion of undisplayed Supervisor checklist text.

1. Admin assignment fix and Technician receipt.
2. Remaining GLASS workflow.
3. Remaining MASONRY workflow.
4. QT-KT-01 applicable steps and forms.
5. Maintenance two-month cadence.
6. Scheduler due-time and duplicate protection.
7. Chat send/receive and authorization.
8. AI inference, retry, timeout, and fallback.
9. RBAC allow/deny matrix.
10. Read-only dev3 deployment/container preflight.
11. PostgreSQL, Nginx, TLS, secret-handling, and storage preflight.
12. Backup, monitoring, worker, and rollback preflight.
13. Verified QA APK and owner-controlled Android handoff, or `HUMAN_REQUIRED`.
14. Local release candidate artifacts and plans, or explicit `HUMAN_REQUIRED` for signing.
15. Full 526-case regression matrix update and evidence-backed final status.

