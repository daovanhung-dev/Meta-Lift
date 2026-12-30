# ML-SUP-005 — Phase 04 Technical Workflow & Maintenance

Received 2026-12-29 in the dedicated ChatGPT Android Supervisor conversation. `EXECUTION_MODE: COMPLETE_PROJECT_LIFECYCLE`. Phase 04 is authorized; Phase 00 is ACCEPTED and Phases 01–03 are PARTIAL_ACCEPTED. Android E2E is BLOCKED, `SUPERVISOR_APPROVED` is FALSE, and release is NOT_READY.

## Objectives

1. Verify the Admin assignment UI fix in the current Flutter Web QA build.
2. Verify that the assigned technician receives and can view the project.
3. Complete the technical workflow against the approved QT-KT-01 baseline.
4. Validate maintenance scheduling, two-month cadence and notification behavior in QA.

## Authorization

**Allowed:** provision or unlock a synthetic Admin in `metalift-bd-qa` through a valid existing account or official project bootstrap/provisioning/recovery mechanism; scoped source changes; isolated QA database writes; QA deployment; Web UI/API/backend E2E; autonomous fixes for reproducible issues inside this directive.

**Prohibited:** authentication bypass or forged JWT; direct DB role elevation; production credentials; disabling authentication; Android MetaLift package or app-data mutation; production write/deployment; business requirement override. Preserve all existing work and keep Supervisor communication in the dedicated thread.

## Task 04.01 — Establish a valid fresh Admin QA session (P0, first)

1. Verify the official CLI/bootstrap/provisioning commands and target database from source and project documentation.
2. Confirm the target is `metalift-bd-qa`.
3. Reuse valid QA Admin credentials if available. Otherwise create a synthetic QA Admin using the official mechanism, or restore its password using the official synthetic-account recovery mechanism.
4. Generate a strong random secret and keep it only in the local approved secret store. Never include credentials in screenshots, reports, Git or the Supervisor conversation.
5. Open a fresh browser context and sign in through the normal UI. Confirm the Admin role and permission to assign a technician.

If official provisioning/authentication is unavailable, report the blocker. Never bypass authentication.

## Task 04.02 — Verify the latest Web build (P0)

Confirm that the local QA Web endpoint serves the newly built artifact containing the template fix. Use a fresh QA browser context without stale app cache/service worker state; keep all API calls pointed at QA. Verify source/build identity and check for JavaScript errors or unexpected network failures. Clear only the dedicated QA browser context's cache if needed; do not affect the owner's browser profile or personal data.

## Task 04.03 — Verify assignment and receipt (P0)

Reuse Session 004 data if still valid:

- Project: `aabd9844-a6e7-4429-8bb9-0c48b4ed69b4`
- Sale handover request: `0443ec4f-b7d3-4282-b6dc-de675c9ff95a`
- Contract request: `536e54d2-ad6d-4bbd-b4d1-f72a427a5a90`

The technician used in Session 004 is locked. Unlock through Admin UI using the standard workflow, or create a new synthetic Technician through the official UI. Confirm old sessions are still revoked and require the technician to log in again.

Test the following: Admin opens the handover request; selects an authorized Technician; leaves template unset when the current API/BD permit; submits; receives a successful business/API response; confirm assignment and state transition in QA database/audit; sign in as Technician; verify the project appears and details are correct; verify an unauthorized account cannot access it. Test locked/missing-permission account, duplicate request and invalid template as supported by the current contract. Keep Admin handover assignment distinct from QT-KT-01 Engineering Manager project assignment.

Close `ASSIGNMENT-001` only when Web UI, API response and persisted QA state all confirm successful assignment and technician receipt.

## Task 04.04 — QT-KT-01 workflow (P1 after assignment)

Source: `docs/bd/QT-KT-01_Quy-trinh-ky-thuat_V261226.md`. Test both GLASS and MASONRY branches. Cover step transitions and authorization, BM-01 through BM-11 where applicable, technical forms, measurements/photos, survey scheduling, payment milestones, audit, BM-10 anomaly handling, failed-inspection branch, and transition to maintenance. Use UI for supported Web steps and API E2E only for steps with no applicable Web UI; record results by platform. All records and media must be marked synthetic.

Do not fabricate signatures, inspection records or real commissioning results. Do not force lifecycle completion with direct database writes. Keep unsupported rules at `DECISION_REQUIRED` and continue independent checks.

## Task 04.05 — Maintenance and reminders (P1)

Use the QT-KT-01 maintenance baseline dated 2026-12-26, including its two-month cycle. Verify valid transition to maintenance; maintenance-role authorization; schedule creation; due scheduler execution; repeated-run idempotency; reminder record creation; applicable BM-11 completion data; BM-10 anomaly record; and creation of the next maintenance schedule. Use a QA test clock or supported simulation; do not change production or Android device clocks. Report `NOTIFICATION_CREATED` separately from `FCM_DELIVERED`; Firebase is not configured and no push delivery may be claimed.

## Task 04.06 — Regression and reporting

Fix reproducible in-scope defects, then run relevant full regression quality gates. Do not interrupt for small bugs; stop only for a business-rule conflict, severe security issue or change outside this authorization. Session 005 deliverables:

- `SUPERVISOR_004_REVIEW.md`
- `DIRECTIVE_005.md`
- `SESSION_005_IMPLEMENTATION_REPORT.md`
- `PROJECT_OWNER_ACTION_REQUIRED.md`
- Evidence under the existing `evidence/` directory.

The report must state QT-KT-01 test counts, passed and failed steps, maintenance outcomes, source diff, API evidence, regression results, and open blockers. Do not repeat the full history.

## Acceptance checklist (16)

1. Establish synthetic Admin QA using official authentication/provisioning.
2. Verify Web uses the latest build.
3. Assign Technician successfully through the UI.
4. Verify Technician receives the project.
5. Close `ASSIGNMENT-001` with UI/API/database evidence.
6. Test project access between accounts.
7. Test QT-KT-01 GLASS branch.
8. Test QT-KT-01 MASONRY branch.
9. Test applicable BM-01 through BM-11 forms.
10. Test transitions and payment conditions.
11. Test maintenance handover.
12. Test scheduler and maintenance cadence.
13. Test next schedule creation and duplicate protection.
14. Fix in-scope defects found.
15. Run full regression quality gates.
16. Update the report and blocker list.
