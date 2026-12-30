# Supervisor Directive ML-SUP-007-A01

Received 2026-12-29 through the dedicated MetaLift Supervisor conversation.

## Authority and boundary

- Primary objective: full real-device Android E2E on the isolated QA app.
- Project Owner authorized installation of the QA APK. Supervisor authorizes real-device QA operation, source fixes, compatible APK updates and regression loops.
- Use synthetic QA data and the `metalift-bd-qa` stack. Do not call APIs directly as a substitute for UI E2E evidence.
- For APK updates, verify package, signer and version compatibility first. Use normal install/update only. Do not uninstall, clear app data, create a different package or interfere with ChatGPT. Stop at Android protection prompts.
- Production deployment remains unauthorized. SEC-001 and SEC-002 remain open; do not use the exposed dev3 credential. Do not treat a healthy dev3 report as Supervisor-verified.

## Required E2E coverage

1. Guest public registration, authentication and access boundaries.
2. Admin Lead intake, account setup, file import and Sale assignment.
3. Sale customer care, interaction history, potential evaluation/AI and visit scheduling.
4. Sale/Admin contract approval, contract photo, signing confirmation and project creation.
5. Customer login, project receipt, address confirmation and project details.
6. Admin/authorized role Technician assignment and `ASSIGNMENT-001` conditions.
7. Technician project receipt, scheduling, survey measurements and photos.
8. QT-KT-01 16-step workflow, applicable BM-01–BM-11 forms, GLASS and MASONRY branches.
9. Authorized inspection and handover gates, including payment conditions.
10. Maintenance assignment, scheduler, BM-11 and next maintenance schedule.
11. Final UI, backend, database and audit-log reconciliation.

Also verify authentication/session/refresh/logout; every role and cross-role access; camera; file picker/Excel; GPS/check-in and denied permission; Chat; notification; real FCM only if QA configuration is valid; deep links; background/foreground/restart; offline/recovery; local storage isolation; validation/loading/error/overflow. Record unconfigured external services as blockers.

## Acceptance

All 16 checklist items in the Supervisor directive require evidence, including QA-only endpoint isolation, all roles, Lead-to-Sale-to-contract, Customer, Technician assignment/receipt, both QT-KT-01 branches, applicable BM forms, handover/maintenance, Android feature checks, auth/RBAC, offline/lifecycle, fixes/regression, updated 526-case matrix and real-device evidence. At least one new complete synthetic project lifecycle must begin on the phone; reuse existing QA records only for regression. Do not mark a case PASS solely from direct API/database activity.

## Parallel ML-SUP-007 gates still active

- Resolve and report the three previously skipped backend tests.
- Complete the 526-case matrix review.
- Rehearse backup/restore and rollback only on isolated QA.
- Continue SEC-001/SEC-002 response and record evidence without secrets.
- Obtain BD approval and final Supervisor acceptance before any production release.

Supervisor directed Luna to start A01.02 immediately and report only at a major checkpoint or a real decision blocker. The user's separate request for 30-minute progress reports remains active.
