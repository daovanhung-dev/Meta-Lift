# Production-readiness test matrix checkpoint

Updated: 2026-12-29 12:51 Asia/Ho_Chi_Minh. Current directive: ML-SUP-008. Release remains NOT_READY.

Baseline: ../QA-20261228-232823/PRODUCTION_READINESS_REPORT.md (source ec1d49c683091ae0b10f1f4069818e75fdb91eda). The historical run is preserved as recorded; this checkpoint adds newer evidence without changing historical results retroactively.

| Area | Current status | Evidence / limit |
| --- | --- | --- |
| Environment and health | PARTIAL | Public production and local QA readiness returned HTTP 200 at 2026-12-29 01:13 +07. This proves availability only. dev3 was checked read-only in the preceding preflight. |
| Backend static checks | PASS | Ruff, format, and mypy passed at 01:29. |
| Backend unit suite | PASS | pytest: 77 passed, 3 skipped. |
| QA-001 PostgreSQL regression | PASS, scoped | Prior isolated run: all nine grants true, 3 tests passed (GLASS-6, MASONRY-4, trigger test). Lead assignment UI remains unverified. |
| Mobile analyze/tests | PASS | flutter analyze clean; flutter test 41 passed. |
| Mobile format | FAIL | Four files reported by dart format --output=none --set-exit-if-changed .; source is unchanged. |
| Web build | PASS | Flutter Web release build completed into /tmp/metalift-web-phase0. There is no separate JS package. |
| Device availability | CONFIRMED | Physical POCO C40, Android 11/API 30, ADB connected. This does not prove MetaLift behavior. |
| MetaLift QA install | PRESENT | QA package 1.0.2/code 3; installed APK exactly matches local debug candidate and certificate. No update was attempted. |
| MetaLift endpoint/UI smoke | NOT_TESTED | APK contains production .env default; effective compile-time QA override and pre-existing app session are unverified. |
| Ollama integration M10 | BLOCKED | Current worker request to configured host returned connection refused. |
| FCM delivery M11 | INCOMPLETE | QA credential absent; no delivery attempted. |
| Asterisk/call center | NOT_VERIFIED | Historical docs mention Asterisk; no service/provider runtime verification or complete scope decision. |
| QT-KT-01 | NOT_TESTED | Draft 2 dated 2026-12-26; 32 tracked steps remain NOT_TESTED. |
| Production release | NOT_READY | No full real-device E2E, accepted release artifact, or Supervisor approval. |

## Existing test-ID totals

| Status | Count |
| --- | ---: |
| PASS | 5 |
| IN_PROGRESS | 5 |
| BLOCKED | 16 |
| NOT_TESTED | 500 |
| Total | 526 |

All 32 QT-KT-01 steps remain NOT_TESTED. The prior QA run marked Android M12–M15 NOT_TESTED because no ADB device was present then. This checkpoint confirms a device and QA package are now attached, but no MetaLift workflow was exercised, so it does not upgrade business/UI test IDs.

## SESSION_002 incremental evidence

The historical 526-ID totals above remain unchanged. These are new observations from the Phase 01 checkpoint:

| Area | Current status | Evidence / limit |
| --- | --- | --- |
| QA endpoint isolation | PASS for build selection | Debug/profile requires an explicit loopback QA URL and uses `metalift_test.db`; release refuses a QA define. QA APK built for port 8002. |
| Device update and login | PARTIAL, then HUMAN_REQUIRED | In-place `adb install -r` first succeeded; QA login screen and separate DB file were observed. Later Android rejected integration-test install and Flutter cleanup reported uninstall failure; package is now absent. No role workflow was exercised. |
| Mobile unit/widget suite | PASS | `flutter test`: 46 passed. |
| Mobile format | PASS | Four requested files format-check clean. |
| Mobile analyzer | PASS | `flutter analyze` passed after the source changes. |
| Device integration test | BLOCKED | Initial run found a stale `ElevatedButton` locator; the test now targets `login-submit`. Rerun was blocked by `INSTALL_FAILED_USER_RESTRICTED`; updated on-device assertion was not executed. |
| QA Ollama | PASS for connectivity/inference | QA worker read model tags and received a non-empty real `qwen2.5:1.5b` inference through a bridge bound only to `172.17.0.1`. Business AI cases remain untested. |
| Gitleaks | PASS with sample-header false positives | History and tracked/unignored tree each had four `generic-api-key` hits, all `Idempotency-Key` examples. APK scan had zero findings. |
| FCM/deep link | NOT_TESTED | QA and production service-account config absent; source handler exists but no push was sent/tapped. |
| Real-device Admin/Sale flow | NOT_TESTED / BLOCKED | No approved credentials for the port-8002 Admin account; no Sale/Technician accounts in that DB; package is absent. |
| Production infrastructure | PASS for read-only checks only | App and DB bind loopback; `metalift_app` is least privilege; Nginx TLS 1.2/1.3 and public readiness passed. No production write/deployment. |
| Draw.io visual review | BLOCKED | 46/46 candidate pages remain blocked because there is no actual page render and reviewer record. |

See `SESSION_002_PHASE01_REPORT.md` for the complete Task01.01–01.08 results and decision-impact table.

## SESSION_003 incremental evidence

The historical 526-ID totals above remain unchanged; this checkpoint does not retroactively reclassify them.

| Area | Current status | Evidence / limit |
| --- | --- | --- |
| Backend static checks and suite | PASS | Ruff check, Ruff format check (393 files), mypy (371 files), and pytest (82 tests) are recorded in `evidence/SESSION_003_BACKEND_GATES.txt`. |
| Flutter static/unit gates | PASS | `flutter analyze` clean; `flutter test` 46 passed after Admin employee create/status UI changes. |
| Flutter Web build | PASS, debug QA only | `flutter build web --debug` used the loopback proxy at port 5174 to isolated QA API port 8002. This is not a release build. |
| Admin create employee | PASS on local QA Web | Actual Admin UI: employee list GET 200, two POSTs 201 (Sale and Technician), refreshed list GET 200. DB confirmed both active with one audit event. |
| Admin create validation | PASS for empty-form required fields | Blank name, login identifier, and minimum password validations display errors; the browser network trace contains no additional POST for that attempt. Other negative cases remain untested here. |
| Admin employee status | PASS on final local QA Web build | Synthetic Sale lock and unlock PATCH returned 200; final lock response had `sessionsRevoked=0` and the snackbar stated no session needed revocation. DB recorded two lock and two unlock events across verification runs, ending active. Blank reason was rejected without PATCH at 390x844. Backend tests cover two-token revocation and open-work rejection. |
| Fresh Web startup | PASS for final clean QA context | Isolated browser context loaded the final debug build with 0 console errors and 0 failed requests. Earlier long-lived-tab startup entries are historical only. |
| Admin employee responsive Web UI | PASS at 390x844 viewport | The list and create dialog fit a mobile-sized browser viewport. This is emulation only, not real Android E2E. |
| Browser console | PASS for final navigation | Zero errors on the final Admin employees navigation. An earlier stale proxy-startup log is not used as final-runtime evidence. |
| Employee account activation/deactivation UI | PASS ON LOCAL QA WEB; DEVICE PENDING | Existing PATCH is wired to employee cards; see status network and DB evidence. Real-device use remains blocked by ML-SUP-003. |
| Full authentication/RBAC matrix | PARTIAL | Admin login and selected backend paths passed. Access-token expiry/tampering, every role allow/deny case, and UI revocation of a live target session remain unverified. |
| WebSocket authorization | NOT_IMPLEMENTED | No WebSocket client or server route was found in this checkout; do not mark the requested WS tests passed. |
| Sale lead flow | PARTIAL PASS | Earlier Session 003 Flutter Web evidence shows synthetic Lead create, CRM detail, and care evaluation. Assignment to Sale remains unverified. AI result 50/100 is a non-passing support signal, not a business decision. |
| Device status | READ_ONLY; E2E BLOCKED | Current package queries found no `com.metalift.metalift_mobile.qa`, including `pm list packages -u`. No Android install, uninstall, app-data, permission, or MetaLift E2E action was performed. |
| dev3 / public health | UNAVAILABLE FROM WORKSTATION | SSH timed out before authentication; both public health calls returned HTTP 000. This does not establish production service health. |
| Release | NOT_READY | No release build/artifact, production rollout/rollback evidence, complete business E2E, or Supervisor approval. |

## SESSION_004 incremental evidence

The historical 526-ID totals above remain unchanged. Session 004 records additional local QA evidence; it does not retroactively upgrade the master test IDs or establish production acceptance.

| Area | Current status | Evidence / limit |
| --- | --- | --- |
| Contract request and approval | PASS FOR LOCAL QA | Synthetic Sale contract request POST created request `536e54d2-ad6d-4bbd-b4d1-f72a427a5a90`; Admin approved it; signing scheduled for 2027-01-15. |
| Contract signing | PASS FOR LOCAL QA | Synthetic photo upload returned 201; confirm returned 200; record `b8db9e90-4d65-4163-b5ef-2d42ceb8efda` reached `CONFIRMED` and created project `aabd9844-a6e7-4429-8bb9-0c48b4ed69b4`. See `evidence/SESSION_004_SALE_SIGNING_CONFIRMED.png`. |
| Customer linkage/address | PASS FOR LOCAL QA | Owner linkage returned 200 and Customer address confirmation returned 200 for the synthetic project. See `evidence/SESSION_004_CUSTOMER_ADDRESS_CONFIRMED.png`. |
| Sale handover to Admin | PASS FOR LOCAL QA | Handover request POST returned 201, ID `0443ec4f-b7d3-4282-b6dc-de675c9ff95a`; Admin list GET returned 200 and rendered its synthetic details. |
| Admin assignment without template | SOURCE FIXED; BROWSER E2E PENDING | Local API template list returned 200 with an empty array. Removed unsupported UI prerequisite because backend `templateId` is optional; empty state says checklist is unavailable. New widget regression verifies controller call with null template. Full Flutter suite passes 47/47. |
| Technician receipt | NOT VERIFIED | Before the assignment fix, synthetic technician project list contained 0 items. No post-fix browser assignment POST was run; receipt remains unverified. |
| Active-session revocation | PASS ON LOCAL QA WEB | Admin lock returned 200 with `sessionsRevoked=1`; subsequent technician project, workflow-site and refresh calls returned 401, and UI showed invalid-session state. Synthetic account remains locked. |
| Flutter gates and Web build | PASS, QA ONLY | `flutter analyze` clean; `flutter test` 47/47; local QA Web debug build completed in 87.5 seconds. Not a release build. |
| Environment | LOCAL QA PASS; REMOTE UNAVAILABLE | Local readiness on ports 5174/8002 returned 200. dev3 SSH timed out and public health returned HTTP 000/connection refused from this workstation. No deployment. |
| Android and release | BLOCKED / NOT_READY | Android MetaLift was not changed or tested. Production status is unverified; Supervisor approval is FALSE. |

See `SESSION_004_IMPLEMENTATION_REPORT.md` and `evidence/SESSION_004_NETWORK_AND_BUILD.md` for detailed scope and limits.

## SESSION_005 incremental evidence

The historical 526-ID totals above remain unchanged. Session 005 adds the following local QA evidence without retroactively changing earlier counts or promoting draft business rules to approved production requirements.

| Area | Current status | Evidence / limit |
| --- | --- | --- |
| Admin assignment and Technician receipt | PASS for assigned synthetic account | Fresh Firefox QA build: Admin assignment POST 201; request persisted `ASSIGNED`; one active Technician assignment; normal Technician sign-in showed the project and its details. `ADMIN-ASSIGNMENT-001` is verified for local QA Web. Independent unassigned-account isolation and all duplicate/invalid-template cases remain incomplete. |
| Flutter gates | PASS for scoped source | `flutter analyze` clean; full `flutter test` 48/48, including the new BM-10 form regression. |
| Flutter Web build | PASS, QA debug only | Build completed in 90.1 seconds with explicit loopback QA proxy. Local build and served JS on ports 5173/5174 match at SHA-256 `19c5d9039abe46e2697bcd54dea24cd2fe767f1c2b3b9ed0bf48e93a5cbcf3fb`. |
| Firefox QA | PASS for tested interactions | Firefox ESR 153.9 loaded the new build. Admin assignment/Technician receipt and BM-10 save were exercised. No uncaught page error observed. 390x844 result is browser viewport emulation only. |
| BM-10 UI defect | FIXED AND VERIFIED | Required fields now rebuild the button state. Widget test and real Firefox keyboard entry confirm the button enables; synthetic issue POST returned 201 and a read-only DB query matched the open issue. No physical defect or measurement was recorded. |
| GLASS workflow | PARTIAL / BLOCKED AT STEP 1 | BM-01 v1 DRAFT returned 200. Site-level Engineering Manager assignment and step completion each returned 409 `ML-REQ-009`; source requires Accounting-confirmed deposit of at least 30,000,000 VND. Existing contract has no confirmed receipt. No gate was bypassed. |
| MASONRY workflow | HISTORICAL QA VIEW ONLY | Existing synthetic MASONRY workflow at step 16 was opened read-only. No new lifecycle was performed in Session 005. |
| Applicable BM forms | PARTIAL | GLASS BM-01 draft and BM-10 synthetic issue were exercised. Other BM-01 through BM-11 forms and branch-specific acceptance remain untested or blocked. |
| Maintenance reminders | PARTIAL / LOGIC SIMULATION | Official QA worker was run twice at 2027-04-25 09:00 Asia/Ho_Chi_Minh. Read-only DB query found 10 sent outbox rows, 10 linked unique engineer notifications and no duplicate schedule reminders. Those are existing synthetic schedules (10 COMPLETED, 10 SCHEDULED), not a new handover from the current project. No matching push-delivery row exists; FCM delivery is not proven. Automatic scheduler timing and next schedule from this project remain unverified. |
| Remote services | UNAVAILABLE FROM WORKSTATION | Current SSH to dev3 timed out; public live/ready checks returned HTTP 000/connection refused. No deploy or production operation occurred. |
| Android and release | BLOCKED / NOT_READY | Android MetaLift E2E remains prohibited by ML-SUP-005. No release build/artifact, production rollout/rollback evidence or Supervisor approval. |

See `SESSION_005_IMPLEMENTATION_REPORT.md` and `evidence/SESSION_005_BUILD_AND_BM10_GATE.md` for the scoped result and exact evidence references.

## SESSION_006 incremental preflight evidence

The historical 526-ID totals and prior classifications remain unchanged. Session 006 has not yet rerun product cases; it records only the authorized read-only infrastructure preflight and local Android artifact identity checks. See `evidence/SESSION_006_DEV3_PREFLIGHT.md`.

| Area | Current status | Evidence / limit |
| --- | --- | --- |
| dev3 access and health | COMPLETED for preflight | SSH and sudo succeeded. Docker/Nginx active, server/PostgreSQL healthy, worker running, 53% disk used, internal readiness and both public health endpoints returned 200. Read-only only. |
| Deployment/image identity | INCOMPLETE | Running server image digest recorded, but deployment path is not a Git checkout and image revision/version/source labels are empty. Older rollback tags exist; no rollback was executed. |
| PostgreSQL/migrations/RBAC | PARTIAL | PostgreSQL 17.12 and `metalift_app` least privilege verified. All inspected push-permission postconditions are true. No migration ledger or 20270106 init mount was found; execution provenance is not established. |
| Nginx and TLS | COMPLETED for observed state | Nginx syntax check passed; TLS cert verified for `metalift.s2w.click` and is valid through 2027-03-22. No config change/reload occurred. |
| Secrets and storage | PARTIAL | `.env` metadata is dev3-owned mode 0600. PostgreSQL and media are named persistent volumes. No secret values were read or reported. |
| Backup, monitoring and rollback | INCOMPLETE | Manual Dec 26 DB/media archives list successfully, but no MetaLift backup schedule or monitored alert service was found. Restore and rollback rehearsal remain untested. |
| Android artifact identity | PARTIAL / owner action required | Existing debug QA and production-signed APK identities, versions and signers were verified locally. They may be stale and require rebuild. Device package query found no MetaLift package. No install attempted. |
| Fresh QA/release APK | COMPLETED as local candidate build | QA APK: `0c59cde9a538d21f921d813b61bb1b04b0e0a8a0b27b4a131f1642a9140057e1`; release APK: `6a6b57837d12a5de79785e4a4986066f2de3dd6ac179a6127a2519db2980fa77`. IDs/signers verified. Neither installed. |
| Flutter Web production build | COMPLETED as local candidate build | `APP_ENV=production`, host `metalift.s2w.click`, `main.dart.js` SHA-256 `24cc9e82883d603a252aa82111ecc8734756424c842523a244aba8c89761a937`. Not deployed or browser-accepted. |
| Versioned backend image | COMPLETED as local candidate build | `metalift-server:rc-20261229-ml-sup-006`, image SHA `a89eaf428720b9b50cf80d88576b9eb5c97cc374393f3c08ed77f083b5c796f0`; local/image `/app/app` tree hashes match. Not pushed or deployed. |
| Flutter/backend regression gates | PASS for current local suite | Flutter analyze, Flutter 48/48, Ruff check/format, mypy 371 files, pytest 79 passed/3 skipped. This does not complete the historical 526-case E2E matrix. |
| Credential security review | REVIEW_REQUIRED | Initial dev3 auth probe echoed the local credential in conversation tool output. No server change occurred; no further dev3 credential use pending Supervisor/Owner decision. |

## SESSION_007 incremental Android and backend evidence

The historical 526-ID counts and prior classifications above remain unchanged. These are Session 007 incremental observations and do not mark the full system matrix complete.

| Area | Current status | Evidence / limit |
| --- | --- | --- |
| QA Android install and endpoint | PASS for current QA candidate | Package/version/signer verified before update. `adb install -r` preserved the installed package and app data. Candidate and pulled installed APK SHA-256 match at `0ff7265296b0b2e751878d933f0db827e34b4ad94f470b67c9534878b6d970a5`; Sale and Technician made real UI requests to QA port 8002. |
| Call note | PASS after fix on physical device | Sale UI POST returned HTTP 202. QA DB has one synthetic CALL/PHONE communication, one analysis operation and one outbox row. A prior UI request was rejected because the device timestamp was slightly ahead of server time; 30-second tolerance now clamps near-future values and retains rejection beyond the limit. |
| Survey schedule location | PASS after fix on physical device | Technician schedule-detail GET returned 200; synthetic QA address is visible in detail and check-in UI. Directions action is visible. External map was not opened, and schedule has zero SiteVisit rows. |
| Backend/mobile regression gates | PASS for current source | Flutter analyze clean; Flutter tests 48/48; backend Ruff, format and mypy pass; pytest 83 passed/3 environment-gated skips. The same three DB-gated tests had passed in an earlier isolated QA run, but were skipped in this latest ordinary run. |
| AI advice language | PASS for scoped QA fix | Real model returned Chinese once; worker CJK guard supplied a safe Vietnamese fallback. A new note completed through the worker and the Sale phone inbox displayed the fallback. Approved AI business rules remain unresolved. |
| Initial survey field work | INCOMPLETE / FUTURE SCHEDULE | Schedule is 2026-12-30 11:59 Asia/Ho_Chi_Minh. No GPS, arrival, measurement or field photo was recorded. |
| QT-KT-01 and later lifecycle | BLOCKED / QA TEMPLATE EMPTY | QA template API remains empty and no authoring UI exists. Checklist, GLASS/MASONRY branches, inspection, handover and maintenance continuation remain incomplete. |
| Notifications, FCM and remaining Android paths | INCOMPLETE | FCM QA configuration is absent. File import, chat, reminder delivery, push-open, deep link, offline/lifecycle and denied-location cases remain untested. |
| Release | NOT_READY | Full 526-case matrix, backup/restore and rollback rehearsals, open security reviews and independent Supervisor acceptance remain incomplete. No production deployment occurred. |
