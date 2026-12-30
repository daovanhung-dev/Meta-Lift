# ML-SUP-003 — Phase 02 execution boundary

Received from the dedicated Android ChatGPT Supervisor thread on 2026-12-29.

## Current direction

- Phase 02 — Auth, RBAC and E2E is in progress.
- Phase 00 is accepted; Phase 01 is partially accepted.
- Android E2E is blocked. Device checks are read-only; do not install, uninstall, update, or mutate MetaLift app data on Android.
- Scoped source changes and writes/deployments to the isolated local QA environment are authorized. Flutter Web QA and backend E2E may continue there.
- Production writes and deployments are prohibited. Do not override unresolved business requirements or self-approve release readiness.
- Release remains `NOT_READY`.
- The Supervisor requested `SESSION_003_IMPLEMENTATION_REPORT`, then will review the evidence and provide the next directive.

## Execution interpretation

This session uses only the `metalift-bd-qa` local stack for QA writes. A local Flutter Web debug build is served through the loopback QA proxy. Android is used only for read-only inspection and the authorized Supervisor conversation. No production service, database, or device MetaLift state is changed.

## Phase 02 work scope

The execution tasks received from the Supervisor are recorded here as the working checklist:

### 02.01 — Device boundary

- Freeze MetaLift operations on Android; retain read-only device/package checks only.
- Do not install, uninstall, update, clear app data, change permissions/security settings, or bypass Android protections.
- Keep the Supervisor conversation available on the phone.

### 02.02 — Authentication, authorization and RBAC

- Cover valid and invalid login, session behavior, access-token validity/expiry/tampering, refresh/revoke, and active/inactive account behavior.
- Cover Admin, Sale, Technician, Customer and Guest permissions with both allowed and denied actions.
- Check ownership boundaries and IDOR/BOLA paths, privilege escalation, Media authorization and WebSocket authorization where implemented.
- Use synthetic QA accounts: at least Admin, two Sale, two Technician and two Customer accounts.

### 02.03 — Backend and PostgreSQL E2E

- Use the real QA API, PostgreSQL schema/migrations and application DB role. Do not jump workflow state by seeding SQL.
- Cover lead intake/import/assignment, Sale care and meetings, contract approval/signing and deposit, customer account, technical assignment/survey, QT-KT-01, installation, inspection/handover, maintenance and recurring service.
- Include GLASS and MASONRY branches, payment/checklist/state rules, audit, rollback and idempotency.
- Mark unresolved BD/QT-KT conflicts as DECISION_REQUIRED.

### 02.04 — QA-safe Flutter Web

- Verify the endpoint is QA-only before login.
- Exercise supported role workflows through real Web UI, capture screenshots/network/console/backend evidence, and repair in-scope source issues.
- Treat Android-only behavior as ANDROID_TEST_PENDING.

### 02.05 — AI pipeline

- Verify real inference, persistence and display, plus timeout/provider failure, retry and invalid-input behavior.
- AI output must remain a support signal and must not make business decisions autonomously.

### 02.06 — Remaining quality gates

- Recheck Dart formatting, backend gates and PostgreSQL integration; record skipped tests and QA/production isolation evidence.
- Assess credential exposure and provide a sourced rotation plan if needed.
- Verify the FCM send/delivery path and determine the Asterisk release scope.
- Reconcile BD P0 and Q01–Q13 decisions.
- Complete Draw.io visual QA only if rendering/reviewer evidence is available.

## Required report categories

The Supervisor requested separate Backend, Web and Android results, with Auth, RBAC, Backend E2E, Web E2E, AI pipeline, quality gates, source diff, evidence, blockers and unfinished work. Product approval remains with the Supervisor.

