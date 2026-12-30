# SESSION_005 — Phase 04 implementation report

Updated: 2026-12-29 09:17 Asia/Ho_Chi_Minh  
Directive: ML-SUP-005  
Plan: Phase 04 — Technical Workflow & Maintenance  
Status: PARTIAL_WITH_BLOCKERS  
Supervisor approval: FALSE / review requested  
Release: NOT_READY

## Scope and environment

Work stayed in the isolated `metalift-bd-qa` stack. Synthetic accounts and records were used through the approved provisioning/UI paths. No authentication bypass, production write/deployment, Android MetaLift package/data operation, physical inspection claim or business-rule override was made. The pre-existing dirty worktree was preserved; no commit or remote deploy was made.

QA Web used Flutter Web debug with `METALIFT_QA_API_BASE_URL=http://127.0.0.1:5174`, static server port 5173 and API proxy port 5174 to QA API port 8002. Firefox ESR 153.9 ran in an isolated profile. Its fresh page loaded `main.dart.js` at 16,524,535 bytes. Local build and copies served on ports 5173 and 5174 have SHA-256 `19c5d9039abe46e2697bcd54dea24cd2fe767f1c2b3b9ed0bf48e93a5cbcf3fb`. The compiled bundle contains the loopback QA endpoint and no production endpoint string. Browser interaction was checked at 1280x861 and at a 390x844 viewport; the smaller viewport is desktop browser emulation, not physical-device acceptance.

## Results against ML-SUP-005

| Acceptance item | Result | Evidence and limits |
| --- | --- | --- |
| 04.01 Synthetic Admin and normal authentication | PASS | Official QA account provisioning succeeded in the isolated Compose project; sign-in through the Web UI confirmed Admin access. Credentials remain in the local 0600 secret store and are omitted here. |
| 04.02 Fresh QA Web build | PASS | Debug build completed in 90.1 seconds. The build and both served copies match by SHA-256. Firefox loaded the new asset; no browser page errors were reported. |
| 04.03 Admin assignment and Technician receipt | PASS for the assigned account | Admin UI assignment POST returned 201 for synthetic project `aabd9844-a6e7-4429-8bb9-0c48b4ed69b4` and request `0443ec4f-b7d3-4282-b6dc-de675c9ff95a`. QA DB showed request `ASSIGNED` and one active assignment to `QA-S005 Technician E2E`; the prior synthetic assignment was `REPLACED`. Normal Technician sign-in showed the project in the list and details. This closes `ADMIN-ASSIGNMENT-001` for local QA Web. Full access isolation across an independent unassigned account, duplicate requests and every invalid-template case remain untested. |
| 04.04 QT-KT-01 GLASS | PARTIAL | Synthetic site `3d2bae78-4aee-4e7e-a0e3-81238e1729bf` stayed at step 1. BM-01 GLASS draft save returned 200 and persisted as version 1 `DRAFT`; BM-10 synthetic issue create returned 201 and persisted as `OPEN`. Engineering Manager assignment and step-1 completion each returned 409 `ML-REQ-009`. No later step or physical form was forged. |
| 04.04 QT-KT-01 MASONRY | PARTIAL / historical QA view | A previously existing synthetic MASONRY workflow at step 16 was opened read-only. It is not a new Session 005 run and does not establish a fresh lifecycle or acceptance of every BM form. |
| 04.05 Maintenance handover and cadence | PARTIAL | The current GLASS project cannot reach maintenance while its required deposit/engineering assignment gate is unmet. The official QA worker was run twice at 2027-04-25 09:00 Asia/Ho_Chi_Minh for existing synthetic schedules. DB verification found 10 sent reminder outbox rows, 10 unique linked engineer notifications and 0 duplicate schedule reminders. The QA DB has 10 completed and 10 scheduled maintenance records from existing data. This does not prove a newly handed-over project, next-schedule creation for this project or automatic scheduler timing. No matching push-delivery rows exist; report only `NOTIFICATION_CREATED`, not `FCM_DELIVERED`. |
| 04.06 Regression and report | PASS for scoped Flutter fix | `flutter analyze` passed; `flutter test` passed 48/48. The final Flutter Web debug build passed and the BM-10 action was repeated in Firefox. This does not constitute full release regression or final production review. |

## BM-10 defect and source change

In the issue dialog, the Save button read `_summary.text` and `_owner.text`, but neither required `TextField` requested a widget rebuild when text changed. The button therefore stayed disabled after users entered valid data. Added `onChanged: (_) => setState(() {})` to both required fields and added `mobile/test/modules/shared/site_workflow_screen_test.dart`.

The regression test opens the actual workflow screen, verifies the initial disabled state, enters both required values, verifies the button enables, taps Save and checks the submitted `workflow.issue.create` payload. On Firefox, real keyboard input through the UI also enabled Save. The browser automation `fill` helper alone did not model Flutter keyboard input reliably, so it was not used as evidence of the app defect or of the fix.

The synthetic QA issue is `a2ffd098-288e-476c-a1a3-8a2598badcdf`: step 1, sequence 1, summary `QA synthetic BM-10 form validation; no physical defect reported.`, owner `QA test owner`, due 2027-01-05, status `OPEN`, with no cost or gap measurement. The successful POST and read-only QA DB row agree. It remains open to avoid recording a fabricated physical resolution.

## Quality gates and infrastructure

- `flutter analyze`: PASS, no issues.
- Focused BM-10 widget test: PASS.
- Full `flutter test`: PASS, 48/48.
- `flutter build web --debug --dart-define=METALIFT_QA_API_BASE_URL=http://127.0.0.1:5174`: PASS, 90.1 seconds.
- Firefox UI: PASS for Admin assignment/Technician receipt already recorded in this session, and BM-10 validation/save on the final QA build. The reviewed API calls went to `127.0.0.1:5174`; expected business failures were the 409 QT-KT-01 gates and the earlier 404 from a Technician without site-level Engineering Manager assignment. No uncaught page error was observed.
- Backend source was not changed by this scoped BM-10 repair; backend lint/test suite was not rerun in this report. The worker simulation and DB checks were performed only in the local QA stack with read-only verification queries.
- Current dev3 SSH check timed out before authentication. Public live and ready checks returned HTTP 000/connection refused. Remote service health is unverified; no deployment was attempted.
- Android MetaLift E2E remains blocked by ML-SUP-005. The physical device was not used to install, update, uninstall or alter MetaLift data.

## Remaining blockers

1. The existing contract has no confirmed deposit of at least 30%; QT-KT-01 Engineering Manager assignment and step 1 remain blocked by the business/API gate. Do not create or confirm a synthetic payment without the proper QA business flow and approval.
2. Full GLASS and MASONRY lifecycle coverage, BM-01 through BM-11 where applicable, inspection/failed-inspection transitions, real measurements/photos, commissioning and maintenance handover are incomplete.
3. Cross-account project isolation, duplicate request and invalid-template cases are not fully exercised after the final build.
4. Current-project maintenance schedule creation, automatic scheduler-cycle proof, next-schedule creation and FCM delivery remain unverified. FCM QA pairing/configuration is absent.
5. Android MetaLift E2E remains prohibited by the active directive. It is not replaced by the 390x844 browser viewport.
6. dev3 and public production health are unreachable from this workstation. No production deployment, release build, rollback rehearsal or release artifact verification occurred.
7. Business decisions, QT-KT-01 approval, AI acceptance rules, privacy/RBAC provenance, Draw.io review and independent final Supervisor approval remain open.

## Evidence index

- `evidence/SESSION_005_TECHNICIAN_PROJECT_LIST.png`
- `evidence/SESSION_005_TECHNICIAN_PROJECT_DETAIL.png`
- `evidence/SESSION_005_TECHNICAL_MANAGER_WORKFLOW_STEP1.png`
- `evidence/SESSION_005_GLASS_BM01_DRAFT.png`
- `evidence/SESSION_005_MASONRY_WORKFLOW_EXISTING_QA.png`
- `evidence/SESSION_005_BM10_FORM_ENABLED.png`
- `evidence/SESSION_005_BM10_ISSUE_SAVED.png`
- `evidence/SESSION_005_BM10_MOBILE_VIEWPORT.png` (390x844 browser viewport, not Android)
- `evidence/SESSION_005_BUILD_AND_BM10_GATE.md`

## Request to Supervisor

Please independently review Session 005 and its evidence. Confirm the next authorized Phase 04 action, especially how the synthetic QA payment prerequisite should be satisfied through the supported business UI or whether that scenario must remain blocked. Keep Android E2E blocked and release `NOT_READY` until all required gates have independent evidence and the Supervisor explicitly approves them.
