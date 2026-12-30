# META LIFT — SESSION 001 DISCOVERY REPORT

## 1. Session information

| Field | Value |
| --- | --- |
| Session | SESSION_001_DISCOVERY |
| Directive | ML-SUP-001 |
| Agent / phase | GPT-6.0 Luna / DISCOVERY_AND_BASELINE |
| Execution time | 2026-12-29 01:41 Asia/Ho_Chi_Minh |
| Git branch / commit | develop / ec1d49c683091ae0b10f1f4069818e75fdb91eda |
| Worktree | Existing QA-001 edits and report preserved; this session added discovery documents only. |
| Source coding | NOT_AUTHORIZED_YET; no source files changed. |
| Overall status | PARTIAL_WITH_BLOCKERS; production NOT_READY. |

The Supervisor supplied a nine-phase master plan. Phase 00 alone is currently authorized. Source-code modification, later phases, release approval, and production deployment are not authorized by this directive.

## 2. Repository context

### Project structure and architecture

- Root modules are mobile/, backend/, infra/, deploy/, docs/, and tools/.
- Actual source is Flutter/Dart for Android and Flutter Web, FastAPI/Python modular monolith, PostgreSQL, Docker Compose, and Nginx. There is no separate JavaScript package.json or root Web package. This differs from the Supervisor's historical React/TypeScript summary; current repository evidence takes precedence for implementation planning.
- Mobile README documents Dio, GoRouter, app configuration, local SQLite, role feature modules, and Flutter Web. Repository Mobile rules are under .agents/rules/mobile/; backend style rules are under .agents/rules/backend/.
- Relevant routes/context read: root AGENTS.md, .agents/INDEX.md, .agents/workflows/project-workflow.md, .agents/architechture/init.md, backend architecture documents, docs/INDEX.md, docs/AgentReference.md, original BD, QT-KT-01, README.md, backend/mobile READMEs, governance readiness/open-issue docs, the production-readiness skill and its three operating references, and existing QA reports.
- All individual API catalogs, all UI designs, and all 46 diagram pages were not exhaustively inspected in this discovery pass; their design/visual readiness is explicitly unresolved.

### Git history and existing changes

- a1e643a is an ancestor of current HEAD. The two commits after it are 5a8ac4d (seed account and database guide material) and ec1d49c (PostgreSQL connection guide and QA report documentation).
- Existing uncommitted work was not attributable to an owner from git status; it is preserved unchanged: README.md, compose.yaml, backend/tests/test_push_trigger_db.py, infra/migrations/20270106_push_app_permissions.sql, and the earlier QA-20261228-232823 report.
- The QA-001 permission migration has only been applied to local QA. No dev3 or production deployment occurred.
- This session added mission checkpoint/report files under docs/reviews/production-readiness/supervised-mission/.

### Conventions and skills

- Root workflow requires BD, read-only dev3 status, task classification, routed context, deployment/test boundaries, and an evidence-based handoff.
- Relevant skill: .agents/skills/metalift-production-readiness/. It requires isolated QA, role-aware real-device workflows, no authentication/RBAC bypass, no real customer data, and explicit evidence limitations.
- Backend and Mobile conventions are routed by .agents/INDEX.md; this session did not change code.

## 3. Business design

| Item | Current repository evidence |
| --- | --- |
| Original BD | docs/bd/bd.md, authoritative business roadmap source in docs/INDEX.md. |
| Technical workflow | docs/bd/QT-KT-01_Quy-trinh-ky-thuat_V261226.md, draft 2 dated 2026-12-26, approval fields blank. Supervisor history says it was selected as a priority source for technical workflow; it is still a draft. |
| Requirements and test inventory | Governance traceability lists 27 candidate requirement rows; latest runtime-oriented readiness report tracks 526 Test IDs. These counts are different units. |
| Documentation status | V1.2 is BLOCKED / REVIEW_REQUIRED, not approved as a single source of truth. Q01–Q13 evidence is absent from this checkout; 46/46 candidate diagram pages remain blocked for visual QA. |
| Roles | README documents ADMIN, SALE, TECHNICIAN, CUSTOMER. Guest is separately present in API/docs; its authority and scope still need explicit mapping. |
| Business process | BD covers lead intake, Sale care/AI/signing, handover/assignment, survey and technical progress, installation, inspection/handover, and maintenance. QT-KT-01 contains 16 steps and BM-01–BM-11, but has no recorded approver. |

Do not infer lifecycle or acceptance rules for contracts/projects/sites, RBAC, privacy/recording, AI thresholds and actions, scheduling/retries, GPS, maintenance/warranty, technical forms, or business exceptions. These remain in docs/governance/OpenIssues.md.

## 4. Infrastructure

| Environment/service | Evidence | Status |
| --- | --- | --- |
| Public production API | https://metalift.s2w.click/health/ready returned HTTP 200 and success=true at 2026-12-29 01:13 +07. This is availability evidence only. | PASS for health only |
| Local QA API | http://127.0.0.1:8002/health/ready returned HTTP 200 and success=true at 01:13 +07. | PASS for health only |
| Local Docker QA | metalift-bd-qa and metalift-qa server/Postgres containers healthy; both workers up. No containers changed. | PASS for observed status |
| dev3server | Prior read-only SSH/sudo inspection: Docker/Nginx active; server/Postgres healthy; worker up; nginx config and local readiness passed; about 24 GiB free. No remote write/deployment. | PASS for prior observation; not a new deployment proof |
| PostgreSQL app role / Push | All nine expected metalift_app grants on Push tables/sequence currently true on metalift-bd-qa. | PASS for local QA grants only |
| QA-001 integration | Prior isolated database regression passed (3 tests, 13.37s), including GLASS-6 and MASONRY-4; QA report records no FCM requests. Lead assignment UI remains unverified. | PASS for scoped technical regression |
| Worker / Ollama | QA worker request to http://host.docker.internal:11434/api/tags returned ConnectionRefusedError at 2026-12-29 01:13 +07. Model configured in history is qwen2.5:1.5b. | BLOCKED — ENV-001 |
| FCM | QA worker does not have its service account; Android client Firebase project pairing and real delivery are unverified. No message sent. | INCOMPLETE |
| Storage | Prior QA evidence: process-level media volume read/write/delete passed; client URL access was not verified. | IN_PROGRESS |
| Asterisk / call center | Some design/history material mentions self-managed Asterisk; no Asterisk service or verified provider integration was observed in the current Compose list/source route. Consent, storage/retention and release scope remain unresolved. Do not infer OUT_OF_SCOPE. | NOT_VERIFIED |
| Deep links | Push-open handling exists in source, but no real FCM delivery/tap-to-record workflow was tested. | NOT_TESTED |

No public PostgreSQL port, firewall rule, secret, production record, or production application setting was changed.

## 5. Android device

| Field | Value |
| --- | --- |
| Device | Physical POCO C40 (220333QPG, codename frost), ADB short serial 12b304f9. |
| Android / timezone | Android 11 / API 30 / Asia/Ho_Chi_Minh. |
| ChatGPT app | com.openai.chatgpt, already signed in; mission chat preserved. User-requested hello was sent in a separate new conversation, which replied “Hello Hùng! 👋”. |
| MetaLift QA package | com.metalift.metalift_mobile.qa, version 1.0.2, code 3, DEBUGGABLE, target SDK 36. |
| Build variant | QA debug artifact app-debug.apk. Installed APK and local candidate have identical SHA-256 9b20864f56eee0d658da6bfe75d448c8281530e1b9bca9e57189ce5ba54d9bd8; signer SHA-256 c6eebd815122428460498eb9b79bab368ec724ea283c44cecd8f4dcf49c7516f. |
| Update compatibility | Signature matches that QA debug artifact. No install/update was performed; this does not prove an upgrade on device. |
| Endpoint | The installed artifact's .env contains the production default https://metalift.s2w.click. Source supports compile-time override METALIFT_QA_API_BASE_URL, but its effective value in the installed APK was not established. |
| App state | ChatGPT is foreground. MetaLift was not opened, logged in, or used for business transactions. No app was force-stopped, uninstalled, or cleared. |
| Existing Flutter run | PID 317565 and frontend server PID 317632 remain active; not stopped/restarted. |
| Device smoke | NOT_TESTED for MetaLift. Endpoint uncertainty and unknown pre-existing app state make launch unsafe for a QA assertion. |

## 6. Baseline quality gates

| Gate | Result | Evidence |
| --- | --- | --- |
| Backend Ruff | PASS | uv run ruff check . |
| Backend formatting | PASS | uv run ruff format --check . — 392 files already formatted |
| Backend mypy | PASS | uv run mypy app — 371 source files |
| Backend pytest | PASS | uv run pytest — 77 passed, 3 skipped in 6.96s |
| PostgreSQL integration / QA-001 | PASS, prior isolated run | 3 passed in 13.37s; GLASS-6, MASONRY-4 and trigger regression; qa-regression.md. No lead assignment UI pass. |
| Flutter analyze | PASS | No issues found (7.2s). |
| Flutter tests | PASS | flutter test — 41 passed. |
| Dart format | FAIL | dart format --output=none --set-exit-if-changed . returned exit 1 and reported integration_test/login_test.dart, lib/modules/shared/site_workflow_screen.dart, test/modules/shared/feature_catalog_screen_test.dart, and test_driver/integration_test.dart. No files were modified. Source-format repair awaits authorization. |
| Flutter Web build | PASS | flutter build web --release --output=/tmp/metalift-web-phase0, completed in 90.1s. Output is outside the repository. No separate JavaScript/Web package was found. |
| Web-specific lint/type/test | NOT_APPLICABLE as a separate package | Web shares the Flutter source and test suite. |
| Real-device MetaLift smoke | NOT_TESTED | Effective endpoint and current QA app session not proven. |
| Git diff check | PASS | git diff --check. |

The QA-001 integration evidence predates the 01:29 report timestamp but matches the current source baseline; it is cited rather than rerun against a non-isolated database.

## 7. Historical blocker verification — QA-001

| Field | Finding |
| --- | --- |
| Reproduced/resolved | Technical regression was rerun after the local permission fix in an isolated QA database. It passed 3 tests in 13.37s. |
| Root cause | Compose ran Android Push grants before metalift_app was created; conditional grants were skipped and initialization did not reapply them after role creation. |
| Current status | All nine expected grants currently test true on metalift-bd-qa. QA-001 is technically resolved on local QA. |
| Relevant files | compose.yaml, infra/001_app_role.sh, infra/migrations/20261231_android_push.sql, infra/migrations/20270106_push_app_permissions.sql, backend/tests/test_push_trigger_db.py. |
| UI workflow | Lead assignment through the MetaLift app remains unverified. |
| Deployment | No dev3/production source or database update. |
| Evidence | /home/daovanhung/.local/state/metalift/qa/QA-20261228-232823/fix/qa-regression.md and existing production-readiness report. |

Do not conflate QA-001 with OI-QA-001, the separate missing business Q&A provenance issue.

## 8. Current defects and gaps

| Severity/source | Component | Description | Current state |
| --- | --- | --- | --- |
| P1 / ENV-001 | AI worker networking | Worker cannot reach configured Ollama host; blocks M10 and downstream AI cases. | OPEN / BLOCKED |
| Not yet assigned | Mobile formatting | Four Dart files fail format check. | Baseline FAIL; not repaired because coding is unauthorized. |
| P1 / QA-001 | Push-trigger DB grants | Permission failure repaired in local QA; technical regression passes. | RESOLVED locally; UI and deployment not verified. |
| P0 governance | Business and security rules | Q&A provenance, lifecycle/cardinality, RBAC, privacy/retention, AI, schedule, GPS, maintenance/warranty, technical form decisions are open. | OPEN |
| Not classified | QA endpoint | QA package carries production default; effective compile-time override is unknown. | Blocks safe app smoke test. |
| P1 / QA configuration | FCM | QA service account and client project pairing absent. | INCOMPLETE |
| Not classified | Credential exposure | Historical context mentions a database credential exposure. No verified incident closure/rotation evidence was found in inspected files. Gitleaks is not installed; no full history scan was run. No secret value was collected or sent. | Resolution unverified |
| P1 governance | Diagram visual QA | 46/46 candidate pages are blocked for visual review. | OPEN |
| Not classified | Asterisk/call center | Provider, service health, consent, and release scope remain unverified. | OPEN |

## 9. Requirements traceability

The full candidate trace is docs/governance/TraceabilityMatrix.md; the current 526-ID execution matrix is in ../QA-20261228-232823/PRODUCTION_READINESS_REPORT.md. The latest matrix summary is in TEST_MATRIX.md.

| Requirement/function group | BD reference | Role(s) | Current test evidence |
| --- | --- | --- | --- |
| Lead intake/import/assignment | Original BD lead and Sale flows; Admin catalog | Admin, Sale | UI cases remain NOT_TESTED. QA-001 trigger regression passed technically; assignment UI not tested. |
| Sale care, AI, contract/signing | Original BD Sale flow; Q02–Q05 open provenance | Sale, Admin, Customer | Mostly NOT_TESTED; AI blocked by ENV-001; contract semantics not approved. |
| Handover/project/technical assignment | Original BD handover; Q05/Q06 and OI-M01/M02 | Admin, Sale, Technician, Customer | NOT_TESTED end-to-end; assignment and ownership decisions need approval. |
| QT-KT-01 technical workflow | Draft 2, 16 steps, BM-01–BM-11 | Sale, Technician, Technical Manager, other named operational roles | All 32 tracked steps NOT_TESTED; draft approver blank. |
| Maintenance, schedule, notification | Original BD; Q07/Q11 and service docs | Technician, Customer, Admin | Runtime flow NOT_TESTED; scheduler semantics open; FCM configuration absent. |
| AI and Admin instruction flow | Original BD G; Q03/Q12 | Admin, Sale, AI worker | Worker-to-Ollama blocked; acceptance rules not approved. |
| Guest/public registration | BD and Guest API catalog | Guest / Customer | Roles/API source exist; real registration/OTP and access behavior not fully validated. |

This is a discovery mapping, not a claim that source/API/screen presence proves a requirement or access rule.

## 10. Release scope and dependencies

- Mandatory candidate coverage remains flows A–G, all documented roles including Guest, and the technical workflow subject to its recorded draft/approval status.
- AI worker/model is unreachable from worker. AI must remain recommendation-only unless an approved decision says otherwise.
- FCM/deep link client/server configuration is incomplete; delivery, OS notification, role recipient, and tap-to-record behavior are not tested.
- Call center/Asterisk is mentioned in design material, but no current service/provider and no authoritative complete privacy/consent/retention decision were verified. Do not silently remove it from release scope.
- Human-required decisions: restore/confirm Q01–Q13 approvals; settle business lifecycle, resource-level RBAC, privacy/retention, technical forms/acceptance, reminder semantics, GPS rules, AI authority, and service lifecycle. Historical credential-exposure incident needs verified disposition.
- No release artifact or production rollout is accepted by this report.

## 11. Risks and blockers

| Priority | Risk/blocker | Impact |
| --- | --- | --- |
| P0 | Missing authoritative Q&A and unapproved V1.2 business model | Cannot use candidate details as accepted business truth or claim full requirements coverage. |
| P0 | RBAC/privacy/technical acceptance and lifecycle decisions open | Security and business E2E acceptance cannot be completed reliably. |
| P1 | ENV-001 Ollama connection refused | Blocks AI validation and dependent cases. |
| P1 | FCM QA credentials absent | Blocks real push-delivery and deep-link verification. |
| Unassigned | QA APK's effective API endpoint unknown | Starting the app may target production; device smoke test withheld. |
| Unassigned | Historical credential exposure has no verified incident closure; no scanner installed | Cannot claim secret hygiene or rotate safely without scoped evidence. |
| Unassigned | Four Mobile files fail format check | Quality gate remains failed; code changes currently unauthorized. |
| Unassigned | Asterisk provider/service/requirements unknown | Release scope and tests remain undefined. |
| P1 | Diagram visual QA 46/46 blocked | Documentation candidate cannot become approved baseline. |

## 12. Recommended next actions

1. Supervisor reviews this evidence and decides whether Phase 00 is accepted or requests additional discovery.
2. Supervisor issues the concrete Phase 01 plan with exact files, DB/API operations, risk boundary, rollback, test environment, and acceptance criteria. Current code-modification authorization remains false.
3. Before any MetaLift UI test, prove the installed QA artifact's effective backend endpoint and current authenticated state without reading or sharing tokens; only then launch QA and use designated synthetic accounts.
4. Keep the historical credential incident unresolved until a redacted scan/incident record and safe rotation status are evidenced. Do not include credentials in chat or reports.
5. Resolve ENV-001 through an explicitly scoped isolated QA path; configure isolated FCM only when authorized and verify client/server project pairing.
6. Preserve open business decisions and request authoritative sources instead of deriving new acceptance behavior.

No source or infrastructure fix is proposed as already approved. The next actions depend on Supervisor review and Phase 01 directive.

## 13. Evidence

- Git status/history: current git status, git log a1e643a..HEAD, and source diff were inspected; baseline and tracked changes are recorded in this report.
- Health: public and local QA /health/ready returned 200 at 01:13 +07.
- QA-001 regression: /home/daovanhung/.local/state/metalift/qa/QA-20261228-232823/fix/qa-regression.md.
- Full existing QA matrix: ../QA-20261228-232823/PRODUCTION_READINESS_REPORT.md.
- Current device screenshot for requested Hello: /home/daovanhung/.local/state/metalift/mission/SESSION_001_DISCOVERY/chatgpt-hello-sent.png.
- QA package/APK SHA-256 and signing certificate fingerprint are recorded in §5; no APK was installed or replaced.
- Baseline test output: Ruff, format, mypy, pytest, Flutter analyze/test, Flutter Web build, and Dart format check results are recorded in §6. Web artifact is at /tmp/metalift-web-phase0.
- No secret values or real customer data were collected, written, or sent.

## 14. Final session status

DISCOVERY_STATUS: PARTIAL_WITH_BLOCKERS  
PRODUCTION_STATUS: NOT_READY  
SUPERVISOR_APPROVED: FALSE  
REQUEST_NEXT_DIRECTIVE: TRUE

The report is prepared for the dedicated Supervisor mission conversation. Request review, missing-evidence feedback, and the next Phase 01 directive.
