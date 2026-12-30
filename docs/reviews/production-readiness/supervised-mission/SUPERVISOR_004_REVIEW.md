# Supervisor Review 004

Received: 2026-12-29, dedicated ChatGPT Android conversation “Giám sát phát hành MetaLift”. The response was reviewed from the connected Android app; screenshots are stored as `evidence/SESSION_004_SUPERVISOR_REVIEW_004_*.png`.

## Mission checkpoint

| Phase / gate | Supervisor status |
| --- | --- |
| Phase 00 — Discovery | ACCEPTED |
| Phase 01 — Infrastructure | PARTIAL_ACCEPTED |
| Phase 02 — Authentication/RBAC | PARTIAL_ACCEPTED |
| Phase 03 — Business workflow | PARTIAL_ACCEPTED |
| Phase 04 — Technical workflow & maintenance | AUTHORIZED |
| Android E2E | BLOCKED |
| Production release | NOT_READY |
| Supervisor approval | FALSE |

The Supervisor accepted Session 004's reported synthetic workflow through contract approval, photo upload/signing confirmation, project creation, customer address confirmation and Admin receipt of the Sale handover request. These results remain local QA evidence.

## Defect and authentication review

- `ASSIGNMENT-001`: `FIXED_PENDING_VERIFICATION`. Root cause is a UI/backend contract mismatch. The template prerequisite may be removed if the current API contract and BD confirm that the template is optional. The widget regression passes, but the running Web build has not yet verified the fix.
- Do not mark the defect closed until Admin assigns successfully through Web UI and the technician receives the project. Corroborate the UI with API response and database state.
- Active session revocation is accepted: `sessionsRevoked=1`, followed by 401 for project, site and refresh requests. This closes the specific Session 003 evidence gap, not the complete Authentication/RBAC matrix.

## ML-SUP-005 authorization

The Supervisor authorized Phase 04 execution and specifically approved creating or using a synthetic Admin account in the `metalift-bd-qa` database. Authorized provisioning paths are existing valid QA credentials, the project's official CLI/bootstrap command, an official QA provisioning script, or the official synthetic-account password recovery mechanism.

Prohibited actions remain: direct database role elevation, hand-crafted JWT/auth bypass, production credentials, disabling authentication, Android package/data mutation, production writes/deployment, and changes that override business requirements.

The first action is to establish a fresh authenticated Admin QA session. Validate the new Web build and current QA endpoint, then perform Admin assignment and technician receipt using the Session 004 project and handover request if they remain valid. Continue through technical workflow and maintenance using the authorized synthetic QA environment.

## Phase 04 acceptance direction

Session 005 checklist has 16 items: establish a valid QA Admin session; verify current Web build; assign through the UI; verify technician receipt; close `ASSIGNMENT-001` with regression evidence; test project access between accounts; exercise QT-KT-01 GLASS and MASONRY paths; test applicable BM-01 through BM-11 forms; validate transitions/payment, maintenance handover, scheduler/cadence, next scheduling/idempotency; fix in-scope defects; run full regression gates; update the report and blockers.

Use the two-month maintenance cycle from QT-KT-01 baseline dated 2026-12-26. Use a QA test clock or simulation, never change production/device clocks. Separate `NOTIFICATION_CREATED` from `FCM_DELIVERED`; Firebase is not configured, so do not claim push delivery. Steps without Web UI may use API E2E, with platform-specific results recorded. Keep unsupported business rules as `DECISION_REQUIRED` and continue independent tests.

Do not fabricate signatures, inspection records or commissioning results. Do not write directly to the database to force workflow completion. Distinguish Admin handover assignment from Engineering Manager project assignment in QT-KT-01.

## Ongoing blockers and reporting

The review retained these blockers: `ANDROID-001` HUMAN_REQUIRED; `INFRA-002` dev3 connectivity BLOCKED; `SEC-001` credential rotation UNVERIFIED; `FCM-001` BLOCKED; BD P0/Q01–Q13 DECISION_REQUIRED; QT-KT-01 approval PENDING; Asterisk release scope PENDING; Draw.io visual QA PENDING; full RBAC coverage PARTIAL; release artifact PENDING.

Do not repeat unchanged blocked operations. Record isolated owner actions in `PROJECT_OWNER_ACTION_REQUIRED.md`. Session 005 report must include QT-KT-01 counts, maintenance outcomes, source diff, API evidence and remaining blockers, without replaying the full history.
