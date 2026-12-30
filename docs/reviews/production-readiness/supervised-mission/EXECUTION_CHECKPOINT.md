# Execution checkpoint

Updated: 2026-12-29 12:51 Asia/Ho_Chi_Minh  
Session: SESSION_008  
Supervisor directive/review: ML-SUP-008 (conditional)  
Phase: Technical workflow unblocking and completion in isolated QA  
Mission state: IN_PROGRESS_WITH_BLOCKERS  
QA changes/builds: AUTHORIZED BY ML-SUP-007-A01  
dev3: NO OPERATION IN SESSION_007; do not use exposed credentials  
Android E2E: PARTIAL ON PHYSICAL QA DEVICE; production app remains untouched  
Supervisor approval: FALSE  
Project release state: NOT_READY

## SESSION_008 — current checkpoint

- ML-SUP-008 authorizes synthetic QA template provisioning, real-device workflow continuation, and QA-only scheduler/database rehearsals. Production changes and release remain unauthorized.
- First task: trace the exact cause of the empty installation-template list through schema, migrations, services, API filters, lifecycle/permissions and Android mapping before adding seed data.
- Current QA app is already installed on the physical POCO C40 and connects to local QA port 8002. No dev3 or exposed credential is involved.
- Acceptance checklist is stated as 0/13 but the Supervisor did not enumerate its items. Do not invent the missing items; task-level evidence is recorded in `DIRECTIVE_008.md`.
- Current directive: `DIRECTIVE_008.md`. Continue the source-backed investigation and preserve `NOT_READY` until the workflow and independent acceptance are complete.

## SESSION_007 — prior checkpoint

- QA APK package `com.metalift.metalift_mobile.qa`, version 1.0.2/code 3, signer unchanged; candidate and installed APK SHA-256 are `0ff7265296b0b2e751878d933f0db827e34b4ad94f470b67c9534878b6d970a5`. Updated in place on physical POCO C40; no uninstall or data clear.
- Sale and Technician sign-ins succeeded on the phone. Sale call-note POST returned 202 after the clock-skew fix; DB contains one conversation, operation and outbox row. Technician schedule-detail/check-in screens show the synthetic address after the API field fix.
- QA API port 8002 returned ready HTTP 200 after the scoped container update. `adb reverse tcp:8002 tcp:8002` is restored. No production or dev3 operation occurred.
- The QA worker source hash matches the local worker change and worker restart. A second synthetic Sale note reached `PUBLISHED`/`SUCCEEDED`; phone inbox displayed the Vietnamese fallback. The older Chinese notification remains unchanged and unread.
- Flutter analyze passed; Flutter tests passed 48/48. Backend Ruff, format and mypy passed; pytest passed (83 passed, 3 environment-gated skips).
- Survey schedule `34de1f9e-e9d9-4d7f-9f67-3faf0535cab4` is `SCHEDULED` for 2026-12-30 11:59 Asia/Ho_Chi_Minh. No SiteVisit or GPS/measurement evidence exists. QA installation-template API remains empty and no template-authoring UI was found.
- Current report: `SESSION_007_IMPLEMENTATION_REPORT.md`; evidence: `evidence/SESSION_007_ANDROID_SURVEY_ADDRESS.png`. Next: continue independent mobile paths and full matrix review; stop checklist-dependent work at the missing authorized template and field work until the scheduled time. Keep release NOT_READY.

## SESSION_006 — historical checkpoint (superseded by SESSION_007)

- Review 005 marked Session 005 and Phase 04 `PARTIAL_ACCEPTED`; the Supervisor could not retrieve the full local Session 005 report from its repo path. Re-send its evidence summary in the next report through the Android Supervisor conversation.
- Directive `ML-SUP-006` authorizes broader QA completion, a read-only dev3 preflight, local release-candidate builds, full regression, and owner handoff preparation. Full terms: `DIRECTIVE_006.md`; review: `SUPERVISOR_005_REVIEW.md`.
- Independently verified dev3 from this workstation at 09:44 Asia/Ho_Chi_Minh: SSH and sudo succeeded; Docker and Nginx active; PostgreSQL and API containers healthy; worker running; filesystem 53% used; internal ready, public live and public ready returned HTTP 200. No server changes were made.
- Read-only preflight details: `evidence/SESSION_006_DEV3_PREFLIGHT.md`. Open findings: deployed tree is not a Git checkout and image labels have no source revision; no SQL migration ledger exists and the DB container has no 20270106 migration mount despite matching effective push grants; no MetaLift backup timer/monitoring service was found; restore and rollback rehearsal remain untested. Existing manual DB/media backup archives were readable from metadata/listing only. No restore/write occurred.
- Android packaging identity is locally verifiable: configured release keystore/properties and keystore are mode 0600; existing production release APK is package `com.metalift.metalift_mobile`, version 1.0.2/code 3, and its signer matches the configured certificate. Existing QA debug APK is `com.metalift.metalift_mobile.qa`, version 1.0.2/code 3, with the previously verified debug signer. Both artifacts may be stale relative to current source and must be rebuilt before handoff. The package is absent from the attached device; no install was attempted.
- Fresh Session 006 local artifacts now exist: QA APK SHA `0c59cde9a538d21f921d813b61bb1b04b0e0a8a0b27b4a131f1642a9140057e1`; production release APK SHA `6a6b57837d12a5de79785e4a4986066f2de3dd6ac179a6127a2519db2980fa77`; Web `main.dart.js` SHA `24cc9e82883d603a252aa82111ecc8734756424c842523a244aba8c89761a937`; versioned backend image is `metalift-server:rc-20261229-ml-sup-006`, SHA `a89eaf428720b9b50cf80d88576b9eb5c97cc374393f3c08ed77f083b5c796f0`. No artifact was installed, pushed or deployed.
- Regression gates passed on the current worktree: Flutter analyze; Flutter tests 48/48; Ruff check/format; mypy 371 files; pytest 79 passed/3 skipped. The historical 526-case system matrix has not yet been reclassified or fully rerun.
- A dev3 authentication probe echoed the local credential to the conversation tool output. No server data/configuration changed. The saved report omits the value; further dev3 credential use is paused pending Supervisor/Owner decision under `SECURITY-SESSION006-SSH-OUTPUT`.
- Next: complete the read-only preflight for deployment/image identity, privileges/migrations, TLS/Nginx, secret handling, worker, storage, backup, monitoring and rollback. Then continue independent QA workflows, prepare a compatible QA APK without installing it, and build only verified local release candidates.
- Android E2E remains `BLOCKED`; app package/data state is not to be mutated. Production release remains `NOT_READY`; Supervisor approval remains `FALSE`.
- Preserve all dirty worktree changes listed by `git status`; no commit or remote deployment.

## Historical Session 003 worktree checkpoint

- Repository: `/home/daovanhung/Desktop/Develop/Meta_Lift`
- Branch and HEAD: `develop`, `ec1d49c683091ae0b10f1f4069818e75fdb91eda`.
- Preserved pre-existing work: `README.md`, `compose.yaml`, `backend/tests/test_push_trigger_db.py`, `infra/migrations/20270106_push_app_permissions.sql`, and the QA-001/report directory.
- Phase 01 source files changed: `mobile/lib/core/config.dart`, `mobile/lib/main.dart`, `mobile/lib/services/push/android_push_notifications.dart`, `mobile/test/core/config_test.dart`, and the integration test finder in `mobile/integration_test/login_test.dart`.
- Four requested Dart files were formatted. No backend source, database schema/data, dev3 config, production config, or deployment was changed.

## Phase 01 outcomes

- Debug/profile endpoint selection now requires a QA loopback URL; release rejects the QA override. QA uses `metalift_test.db`; production keeps the existing `metalift.db` name. All mobile HTTP/upload/download paths continue through `ServiceApi`/`Setting`; no WebSocket client was found.
- A safe debug APK was built with `METALIFT_QA_API_BASE_URL=http://127.0.0.1:8002`. Initial `adb install -r` succeeded; the QA login screen was observed and both database filenames existed after launch. The QA server is the isolated port-8002 stack.
- The integration runner later received `INSTALL_FAILED_USER_RESTRICTED`. Its cleanup reported `DELETE_FAILED_INTERNAL_ERROR`. Current read-only checks show the MetaLift package absent; app-private data cannot be confirmed. No further install/uninstall or data operation was attempted. Device status is HUMAN_REQUIRED.
- A user-level systemd bridge binds Ollama only on `172.17.0.1:11434`; the QA worker fetched tags and completed real `qwen2.5:1.5b` inference. It was not exposed on a public interface.
- Gitleaks v8.30.1 scanned history, tracked/unignored source snapshot, and APK. Four findings in history and current source were documented `Idempotency-Key` samples. APK findings: zero. No secret values were put in the report.
- Flutter format check: four target files, zero remaining changes. `flutter test`: 46/46 pass. Earlier `flutter analyze`: pass. The on-device integration test remains blocked by Android’s installation restriction.
- dev3 was checked read-only: Docker/Nginx active, MetaLift server/PostgreSQL healthy, worker up. Production app and DB binds are loopback. Server/worker connect as `metalift_app`, which is not superuser and lacks CREATEDB/CREATEROLE/BYPASSRLS. Nginx TLS 1.2/1.3 config and a verified TLS 1.3 public handshake passed; readiness returned HTTP 200.
- QA and production FCM service-account values are absent; no FCM send was attempted. Push-open mapping exists in source but is not runtime-tested. Call UI performs `tel:` handoff; no Asterisk/ARI/SIP code or running container was observed.
- Source-backed P0/Q01–Q13 analysis is in `SESSION_002_PHASE01_REPORT.md`. QT-KT-01 remains Draft 2 without an approver. All 46 Draw.io pages remain BLOCKED for visual review.

## Remaining blockers

1. The Android package is absent after test-runner cleanup. Installing again may create a fresh package without prior app data; wait for user/Supervisor decision or a verified restore path.
2. No approved credential source is available for the Admin account on the port-8002 QA stack; it has no Sale/Technician accounts. The port-8001 account set is a different database and must not be silently substituted.
3. QA FCM credentials/client pairing, business Q&A approval, and page-by-page Draw.io visual evidence remain outstanding.

## SESSION_003 — completed work and current checkpoint

- Supervisor review outcome: Phase 00 `ACCEPTED`; Phase 01 `PARTIAL_ACCEPTED`; Phase 02 Auth/RBAC/E2E in progress; Android E2E `BLOCKED`; release `NOT_READY`.
- Session 003 fixed Flutter Admin employee creation and activation/status UI, wiring the existing POST and PATCH routes into the service/controller composition.
- Local QA Web created one synthetic Sale and one synthetic Technician. Each POST returned 201; both DB rows are active and have one creation audit event. The refreshed list shows 44 staff. Blank-form validation was exercised without an API POST.
- The final rebuilt UI locked and reopened the synthetic Sale; both PATCH requests returned 200. Final lock response was `sessionsRevoked=0`, and the snackbar accurately said no session needed revocation. Blank status reason stayed client-side at 390x844. PostgreSQL recorded two lock and two unlock transitions across verification runs and the employee is active at checkpoint. Backend tests cover revoking two live sessions and refusing lock while work remains open.
- After the final status-message fix: format check passed, Flutter analyze passed, Flutter tests passed 46/46, and the QA Web debug build passed in 91.4 seconds. A fresh isolated browser context recorded zero console errors and failed requests. Backend gates: Ruff, format, mypy, and 82 tests passed.
- A fresh isolated browser context loaded the current QA Web build with zero console errors and failed requests. Full role-spanning UI, token edge cases, and Android-only behavior remain incomplete.
- Evidence/report: `SESSION_003_IMPLEMENTATION_REPORT.md` and `evidence/SESSION_003_*`.
- QA stack health is good. SSH to dev3 timed out and public live/ready checks were unreachable from the workstation; production status is therefore not reverified in this session.
- Android package queries were read-only and found no MetaLift QA package. No installation, uninstall, app-data mutation, or Android E2E was performed.
- One synthetic QA Admin password appeared in an intermediate browser-tool echo and was immediately rotated in the isolated QA DB. No production credential was involved; no replacement credential was persisted.
- Session 003 report was sent to the Supervisor. Review 003 accepted it partially and authorized Phase 03. Do not self-approve; release remains `NOT_READY`.

## Supervisor Review 003 and Phase 03

- Session 003: `PARTIAL_ACCEPTED`.
- Phase 02 Auth/RBAC: `PARTIAL_ACCEPTED`.
- Phase 03 Lead, Sale and Contract: `AUTHORIZED` by Review 003. No new directive ID was supplied.
- Direction: prioritize cross-role business workflow over further isolated feature work.
- Keep Android E2E blocked and production release NOT_READY.
- Verify current chat transport and any real-time requirement from BD/design before proposing an architectural change. No WebSocket expansion is authorized.
- Supervisor specifically noted that `sessionsRevoked=0` did not prove live session revocation; recheck UI with an active synthetic target session when the work permits.
- Detailed review: `SUPERVISOR_003_REVIEW.md`.

## SESSION_004 — completed report and Supervisor disposition

- Directive: ML-SUP-004. Phase 03 remains `IN_PROGRESS`; objective is the Lead → Sale → contract → Customer → technician workflow. Android E2E is `BLOCKED`, production is `NOT_READY`, and Supervisor approval is `FALSE`.
- Worktree: branch `develop`, HEAD `ec1d49c683091ae0b10f1f4069818e75fdb91eda`; preserve all pre-existing and unrelated dirty changes. Session 004 changed `mobile/lib/modules/admin/assignment/screen.dart` and added `mobile/test/modules/admin/assignment/screen_test.dart`. Other dirty source/config files predate this scoped fix or belong to prior authorized work; do not overwrite them.
- Local QA cross-role evidence: contract signing `CONFIRMED`, Customer address confirmation succeeded, and Admin viewed the Sale handover request. Synthetic record IDs and screenshots are in `SESSION_004_IMPLEMENTATION_REPORT.md`.
- Defect/fix: Admin assignment screen incorrectly required an installation template even though `AssignmentCommand.templateId` is optional. Removed the guard and added an empty-template explanation. The Flutter widget regression verifies assignment dispatch with a null template.
- Gates: `flutter analyze` PASS; `flutter test` PASS 47/47; Flutter Web QA debug build PASS in 87.5 sec. These are local QA results only.
- Remaining Phase 03 gap: no post-fix browser Admin assignment POST was performed because the authenticated tab retained the old in-memory build and a fresh browser context lacked an Admin session. Technician project receipt remains unverified. Local template API is empty and no authoring route was found.
- Active-session revocation: Admin locked the synthetic technician with an active session; server reported `sessionsRevoked=1`; subsequent technician project/site/refresh calls returned 401. Account remains locked. This resolves the specific local QA evidence gap raised by Review 003, not the full mobile/RBAC matrix.
- Environment: local QA readiness ports 5174 and 8002 returned HTTP 200. SSH to dev3 timed out; public live/ready endpoints returned HTTP 000/connection refused. No production deployment or write was attempted.
- Android: read-only inspection only; no MetaLift Android install/update/uninstall, data mutation, or E2E. Continue to treat device workflow as blocked.
- Report: `SESSION_004_IMPLEMENTATION_REPORT.md` was sent to the dedicated ChatGPT Supervisor conversation. Supervisor Review 004 marked Session 004 and Phase 03 `PARTIAL_ACCEPTED`; it specifically set `ASSIGNMENT-001` to `FIXED_PENDING_VERIFICATION` and authorized Phase 04 through ML-SUP-005. Details: `SUPERVISOR_004_REVIEW.md`, `DIRECTIVE_005.md`.
- Evidence: `evidence/SESSION_004_SALE_SIGNING_CONFIRMED.png`, `evidence/SESSION_004_CUSTOMER_ADDRESS_CONFIRMED.png`, `evidence/SESSION_004_ADMIN_TECH_ACCOUNT_REVOKED.png`, and `evidence/SESSION_004_NETWORK_AND_BUILD.md`.

## SESSION_005 — current checkpoint

- Updated: 2026-12-29 09:17 Asia/Ho_Chi_Minh. Directive ML-SUP-005 remains active. QA-only source changes, writes and Web/API testing are authorized; authentication bypass, Android MetaLift mutation, production writes/deployment and business-rule overrides remain prohibited.
- Task 04.01–04.03: official synthetic Admin provisioning and normal Web sign-in passed. Admin assigned the synthetic project to `QA-S005 Technician E2E` through the UI (POST 201); the persisted active assignment and the technician's project list/detail were verified. `ADMIN-ASSIGNMENT-001` is verified on local QA Web. The separate QT-KT-01 site-level manager assignment is still blocked by its payment prerequisite.
- Task 04.02/04.06: Flutter Web debug build uses `METALIFT_QA_API_BASE_URL=http://127.0.0.1:5174`; final `main.dart.js` SHA-256 `19c5d9039abe46e2697bcd54dea24cd2fe767f1c2b3b9ed0bf48e93a5cbcf3fb`. Files served from ports 5173 and 5174 match the build. Firefox ESR 153.9 loaded the fresh build; no page errors were observed. Browser QA used 1280x861 and 390x844 viewports; the latter is viewport emulation, not Android E2E.
- Fixed BM-10 save-button state by rebuilding when either required field changes and added a widget regression test. On Firefox, actual keyboard entry enabled the button, the synthetic issue was saved through the UI (POST 201), and the UI plus read-only QA DB query showed the same open issue. No real defect, measurement or cost was claimed. `flutter analyze` passed and `flutter test` passed 48/48; Web debug build passed in 90.1 seconds.
- GLASS workflow remains at step 1. BM-01 is a synthetic DRAFT. Engineering Manager assignment and step completion each returned 409 `ML-REQ-009`; source preconditions require a confirmed deposit of at least 30% before assignment. The existing signed contract has no confirmed deposit. No data was forced past this gate. MASONRY evidence is a read-only view of older QA data, not a new Session 005 lifecycle.
- Maintenance simulation: the official QA worker logic was run twice at 2027-04-25 09:00 Asia/Ho_Chi_Minh. Read-only DB verification shows 10 sent reminder outbox rows, 10 linked unique engineer notifications and zero duplicates for that date. These are existing synthetic schedules (10 completed, 10 scheduled), not a handover from the current GLASS project. No linked push-delivery rows exist; FCM delivery is not proven.
- Current blockers: full QT-KT-01 BM/step coverage, site-level technician assignment, payment-confirmation path, maintenance handover/next schedule from the current project, complete cross-account isolation, real physical observations and FCM delivery remain incomplete. Android E2E remains prohibited by the directive. Current SSH to dev3 timed out; both public health checks returned HTTP 000/connection refused. No remote deploy or production operation occurred.
- Full report: `SESSION_005_IMPLEMENTATION_REPORT.md`. Evidence: `evidence/SESSION_005_BM10_*`, existing `evidence/SESSION_005_*`, and `evidence/SESSION_005_BUILD_AND_BM10_GATE.md`. Supervisor approval remains FALSE; release remains NOT_READY. Session 005 report is ready for independent Supervisor review.

## Evidence

- Full report: `SESSION_002_PHASE01_REPORT.md`.
- Device screenshot: `evidence/SESSION_002_QA_LOGIN_SCREEN.png`.
- Historical discovery report: `SESSION_001_DISCOVERY_REPORT.md`.
- Existing QA run: `/home/daovanhung/.local/state/metalift/qa/QA-20261228-232823/`.
- Phase 00 is `ACCEPTED`; Phase 01 is `PARTIAL_ACCEPTED`. Phase 03 is authorized under Review 003; continue and keep release NOT_READY.
