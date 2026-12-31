# META LIFT — SESSION 002 PHASE 01 REPORT

## Session information

| Field | Value |
|---|---|
| Session | SESSION_002_PHASE01 |
| Directive | ML-SUP-002 |
| Phase | 01 — Infrastructure & Blocker Resolution |
| Execution window | 2026-12-29, Asia/Ho_Chi_Minh |
| Git | `develop` · `ec1d49c683091ae0b10f1f4069818e75fdb91eda` |
| Phase result | PARTIAL_WITH_BLOCKERS |
| Supervisor approval | FALSE |
| Release status | NOT_READY |
| Deployment boundary | Local QA only. No dev3 or production write/deployment. |

This report supplements SESSION_001 and preserves its historical results. It does not change the prior QA run’s 526 test-ID counts retroactively.

## Executive result

The QA mobile endpoint is now fail-closed for debug/profile builds, the QA SQLite database is isolated from the prior production-named database, the local worker can reach the real Ollama provider and complete a small inference, four requested Dart files are formatted, and the Flutter unit/widget suite passes 46/46. Read-only production checks confirmed loopback service/database binds, least-privilege application DB access, valid TLS, and healthy readiness.

The required Admin → create Sale/Engineer → create synthetic Lead → assign Sale → Sale sees Lead UI scenario is not complete. The safe QA package was initially updated in place and opened to its login screen. A subsequent device integration-test run was blocked by Android’s install restriction. Flutter’s cleanup then attempted an uninstall; the package is now absent from the device package list, so private app data preservation cannot be confirmed. No further install/uninstall or data operation was attempted. The protected on-device install decision is HUMAN_REQUIRED.

## Task results

| Task | Result | Evidence and limit |
|---|---|---|
| 01.01 — Endpoint resolution | PASS for fail-closed selection and source audit | Debug/profile requires `METALIFT_QA_API_BASE_URL` over HTTP loopback with explicit port; release rejects a QA override. Non-release sets `APP_ENV=test` and opens `metalift_test.db`; production retains `metalift.db`. Mobile HTTP and media calls share `ServiceApi`/`Setting`; no WebSocket client was found. User-triggered map/call handoffs are external-app actions. |
| 01.02 — Safe device update | PARTIAL; current device state HUMAN_REQUIRED | An `adb install -r` QA update first returned `Success`; package ID, version/code and signer matched, no explicit data-clear or downgrade was used, and both old `metalift.db` and new `metalift_test.db` were observed after launch. Login screen evidence is retained below. Later, the integration runner received `INSTALL_FAILED_USER_RESTRICTED`; its cleanup reported `DELETE_FAILED_INTERNAL_ERROR`. The package is now absent. Data may have been removed and no local backup was found. |
| 01.03 — Ollama | PASS for QA worker reachability and inference | Local Ollama remains on `127.0.0.1:11434`. A user-scoped systemd `socat` bridge binds only `172.17.0.1:11434`. The QA worker fetched model tags and generated a non-empty response with `qwen2.5:1.5b`; no model download or external listener was created. |
| 01.04 — Security review | PASS with documented scanner false positives | Gitleaks v8.30.1 scanned Git history, a snapshot of tracked/unignored current files, and the QA APK. History and source scans each produced the same four `generic-api-key` hits on `Idempotency-Key` example headers; none were credential assignments. APK scan: zero findings. No secret values were included in this report. |
| 01.05 — Formatting and mobile tests | PASS for format/unit/widget gates; device integration blocked | Formatted exactly the four named Dart files. `flutter test`: 46/46 passed. `flutter analyze` had already passed after the production-readiness source changes. The integration test’s stale button finder was corrected and format-checked, but the updated test did not complete on-device because Android rejected installation. |
| 01.06 — Integrations | PARTIAL / NOT_CONFIGURED | Worker/outbox, retry and push-open routing exist in source. QA and production FCM service-account variables are empty; the QA APK has no Firebase JSON or Firebase compile-time config. No FCM send or push-open test was attempted. Call UI uses `tel:` handoff; no Asterisk/ARI/SIP implementation or running Asterisk container was found. Business scope remains unresolved. |
| 01.07 — Business decision audit | PASS for evidence inventory | Q01–Q13 meanings and impacts, P0 decisions, source-backed requirements and unresolved owner decisions are recorded below. The QT-KT-01 source remains Draft 2 with no approver. All 46 current Draw.io candidate pages remain blocked for visual QA. |
| 01.08 — Real-device role workflow | NOT_TESTED / BLOCKED | Only the QA login screen was observed before the device package removal. The correct local QA endpoint (port 8002) has three synthetic Admin accounts and no Sale/Technician accounts; the separate port-8001 stack has other UI accounts but is a different QA database. No credential source for those `*_ui` accounts was found. No workflow record was created. |

## Runtime and device evidence

- Local QA API: `127.0.0.1:8002`; its PostgreSQL port is `127.0.0.1:5435`. QA server, worker and PostgreSQL containers were running; the server was healthy. The separate `metalift-qa` stack remains separate.
- USB reverse mapping `tcp:8002` was removed after the device test stopped; no reverse mapping remains.
- The QA build used `METALIFT_QA_API_BASE_URL=http://127.0.0.1:8002`. Final build SHA-256: `495f24b1505f668f63596bbea0caf739fd08951ba7ebf6040b267087dcf373e8`. Signer SHA-256: `c6eebd815122428460498eb9b79bab368ec724ea283c44cecd8f4dcf49c7516f`.
- Screenshot captured before the integration runner cleanup: [SESSION_002_QA_LOGIN_SCREEN.png](evidence/SESSION_002_QA_LOGIN_SCREEN.png). It shows the QA app login screen only; it does not prove successful authentication or business workflow behavior.
- Device was POCO C40 (Android 11/API 30). At the last read-only package check, `com.metalift.metalift_mobile.qa` was absent. The data state is unknown; do not describe the update as a completed data-preserving upgrade after that point. No backup was found in the inspected mission state/project artifacts; device/cloud backups were not checked.
- No QA account, Lead, contract, notification or other business record was created. Direct QA database reads were read-only. The Ollama probe did not write application data.

## Infrastructure, DB and security findings

| Area | Evidence | Result / limit |
|---|---|---|
| dev3 services | Authorized read-only SSH/sudo check: Docker and Nginx active; MetaLift server and PostgreSQL healthy; worker up. | No remote write, restart, migration or deployment. |
| Bind addresses | Production server `127.0.0.1:8000`; PostgreSQL `127.0.0.1:5433`. | No public app or PostgreSQL bind. |
| DB roles | Both server and worker connections returned `current_user=metalift_app`. `metalift_app`: not superuser, no CREATEROLE/CREATEDB/BYPASSRLS. | `metalift_owner` is a separate superuser. The app did not use that owner role in the checked connections. |
| Nginx/TLS | `nginx -t` succeeded. Configuration allows TLS 1.2/1.3; public handshake negotiated TLS 1.3 and certificate verification was OK. Certificate expiry: 2027-03-22. Readiness: HTTP 200. | Availability/TLS evidence only, not product acceptance. |
| Backend logs | No server/worker log lines in the last 60 minutes at check time. | No current log-based evidence of errors or leaked values; this does not prove historical logs were clean. |
| Gitleaks | v8.30.1 official image, history/current source/APK scans. | Four source/history hits were `Idempotency-Key` sample headers; APK zero. A secret scan cannot establish that an earlier external credential incident was contained. |
| APK config | No Firebase JSON in the QA APK; no Firebase define marker or API-key prefix was found. | QA push client remains disabled. Debug artifact is not a release artifact. |

No production secret rotation was performed. Proposed controlled rotation, if an owner confirms a credential was exposed: inventory and confirm affected secret owners; create independent replacement values in an approved secret store; rotate the least-privilege DB login and update server/worker configuration; rotate JWT signing/refresh pepper with an explicit session invalidation plan; issue a Firebase service-account replacement only if that integration is approved; deploy first to isolated QA and verify auth/health/push; schedule production only after owner and Supervisor approval. Never place values in source, reports or logs. Current evidence does not establish a leaked production credential, so it does not justify an unplanned rotation.

## Integration availability from source and runtime

| Integration | Source evidence | Runtime evidence | Status |
|---|---|---|---|
| Ollama | Worker uses configured Ollama URL/model. | Worker-container tags request and real model inference succeeded through the loopback-only bridge. | QA connectivity PASS; AI business scenarios remain untested. |
| FCM | Device registration, durable outbox and worker HTTP v1 delivery code exist. Push retries use exponential delay capped at 900 seconds and mark failed after eight attempts. | QA and production worker service-account JSON are not configured; QA app Firebase keys are absent. | Delivery NOT_TESTED; no send attempted. |
| Push-open/deep link | Role-matched payloads route to project, Lead, schedule or inbox targets. | No push was delivered or tapped. | Source only; NOT_TESTED. |
| Jobs/reminders | Worker loop polls every 10 seconds. Reminder logic uses business timezone; service reminders enqueue D−3/D−2/D−1 (optionally service day). AI analysis retries up to three attempts with one-minute delay. | No clock manipulation or scheduler test was run in this phase. | Implemented paths; due-time and business acceptance unverified. |
| Calls/maps | Call screen opens a `tel:` URI; survey screen hands directions to an external map app. | No call, recording or customer communication was initiated. | Native handoff only. Asterisk/ARI/SIP scope and provider availability remain unresolved. |

## Business source, decision and documentation audit

Authority remains: original [BD](../../../bd/0.bd.md), then approved Q&A records if supplied. The Q&A records cited by V1.1 are absent from this checkout. Diagrams, source code and API catalogs are evidence of implementation/design, not approval of new business rules. QT-KT-01 Draft 2 dated 2026-12-26 is the preferred technical comparison baseline for the supervised mission, but has blank approval fields and remains a draft.

### Open P0 decisions

| Issue | Decision required | Release impact |
|---|---|---|
| OI-QA-001 | Restore Q01–Q13 source answers with approver/date and reconcile claims. | Blocks acceptance of derived requirements, state, API, data, RBAC and tests. |
| OI-M01 | Contract request/approval/signing/rejection/correction and contract-to-project lifecycle. | Blocks contract and handover state/model. |
| OI-M02 | Project/site/elevator/installation-plan ownership and cardinalities. | Blocks technical workflow data model and authorization scope. |
| OI-Q02 | Call/chat channels, recording consent, access and retention. | Blocks communication/privacy acceptance; `tel:` cannot prove in-app recording. |
| OI-Q03 | Sale AI criteria, weights, thresholds, evidence and human review. | Blocks AI result acceptance. |
| OI-Q05 | Provenance for contract approval and project/site/elevator claims. | Blocks lifecycle and data claims derived from V1.1. |
| OI-Q07 | Reminder clock/timezone, reschedule/cancel, stale event, retry and dedupe rules. | Blocks scheduler and notification acceptance. |
| OI-Q08 | GPS reference, accuracy/distance semantics and exception/audit path. | Blocks location acceptance tests. |
| OI-Q10 | Approved survey/OH forms, checklists and technical acceptance criteria. | Blocks technical workflow safety/acceptance. |
| OI-Q11 | Maintenance vs warranty definitions, schedule source and service lifecycle. | Blocks service-state and reminder acceptance. |
| OI-Q12 | AI scope/cadence, wait expiry, authority and post-instruction action. | Blocks Admin/AI operational acceptance. |
| OI-Q13 | Resource/action scope, Admin tiers, evidence access, audit and retention. | Blocks all role/security acceptance. |

### Q01–Q13 meanings and impacts

Question wording below is transcribed from the historical Activity Diagram V1.0; it is not treated as an approved answer. Impact/status is cross-checked against [OpenIssues.md](../../../governance/OpenIssues.md).

| Q | Question area | Impact / status |
|---|---|---|
| Q01 | Intake actor, source of customer data and Sale allocation. | P1; lead intake, deduplication, ownership, RBAC and assignment. |
| Q02 | Phone/Zalo/message collection, consent and retention. | P0; communication, recording, access, privacy and evidence lifecycle. |
| Q03 | Sale scoring criteria, potential/sentiment scale and thresholds. | P0; AI rules, evidence, API/data and human review. |
| Q04 | Failed signing, cancellation or rescheduling. | P1; contract photo acceptance, retry, correction and lifecycle. |
| Q05 | Contract approval, project linkage and homeowner fields. | P0; contract/project/site/elevator model and handover claims. |
| Q06 | Evidence that customer contacted the technician and when Sale handoff closes. | P1; handover ownership, reassignment and notifications. |
| Q07 | Reminder start, send hour, reschedule and cancellation behavior. | P0; scheduler, timezone, stale events, dedupe and delivery. |
| Q08 | GPS loss/invalidity, reference location, threshold and override. | P0; location, privacy, role authority and exception audit. |
| Q09 | Visit-rating scale, non-response and edit rights. | P1; feedback data, permissions and duplicate handling. |
| Q10 | Survey/OH checklist, reports and acceptance criteria. | P0; technical workflow, forms, evidence and safety tests. |
| Q11 | Maintenance/warranty meaning, schedule origin and lifecycle. | P0; service entities, reminders and completion behavior. |
| Q12 | AI cadence/scope, authority and action after Admin instruction. | P0; AI service, audit, permissions and failure handling. |
| Q13 | Error/cancel/timeout, RBAC, security and retention. | P0; all protected APIs, records, screens and security tests. |

### Source requirements versus owner decisions

| Supported directly by original BD | Still requires an authoritative owner decision |
|---|---|
| Four named roles; customer lead data; Sale care and conversation review; contract date, post-sign confirmation and photo; Admin handover and technical assignment; survey and construction updates; daily reminders across three days; location-aware site visit; customer feedback after visits; work through OH and installation; maintenance reminder; AI review asks Admin and waits. | Intake actor/source and allocation; role/resource scope and Admin tiers; call/chat provider, recording consent and retention; exact AI scoring and authority; contract state transitions and project/site/elevator cardinality; reminder wall-clock and cancellation semantics; GPS accuracy/threshold/override; approved technical forms and safety criteria; warranty/service lifecycle; feedback scale; production provider/call-center scope. |

QT-KT-01 expands the technical flow to 16 steps and BM-01–BM-11, including technical roles and payment gates. It remains Draft 2. Implementation evidence or a test pass cannot promote it to an approved business source.

### Diagram visual QA

[RenderReview.md](../../../verification/RenderReview.md) lists 46 pages and marks all 46 BLOCKED: UC 10, AC 11, SD 12, Class 12 and State 1. The checkout has structural XML/inventory checks but no compatible Draw.io rendering evidence. Prior LibreOffice conversion emitted XML text rather than a diagram. Each page needs a real render and recorded reviewer, renderer/version and outcome before visual acceptance.

## Blockers and requested next decision

1. HUMAN_REQUIRED: the Android package is currently absent after the integration runner’s install/cleanup failure. Confirm whether to restore the QA app by a fresh install, knowing its previous app-private DB/session may not be recoverable; otherwise provide a device backup/restore path. The app will not be reinstalled or its data cleared without this decision.
2. Provide an approved credential source for the QA Admin on the port-8002 stack, or an explicit account-bootstrap plan. The separate port-8001 accounts must not be used against port 8002.
3. QA FCM service credentials/client pairing are absent, so no delivery or push-open test can run.
4. P0 business decisions and all 46 visual reviews remain open; Phase 01 acceptance is not release approval.

Please review this report and issue the next explicit directive. `SUPERVISOR_APPROVED: FALSE`; `RELEASE_STATUS: NOT_READY`.
