# Supervisor directives

Mission thread: dedicated ChatGPT Android conversation “Giám sát phát hành MetaLift”.

## ML-SUP-001 — initial discovery directive

Received 2026-12-29. Task: DISCOVERY_AND_BASELINE. Phase: 00 — Discovery & Baseline.
Execution is authorized for discovery. Source-code modification is NOT_AUTHORIZED_YET.
Next checkpoint: SESSION_001_DISCOVERY_REPORT. Supervisor approval: FALSE.
Release: NOT_READY.

The Supervisor supplied a nine-phase master plan:

1. Discovery & Baseline — currently authorized.
2. Infrastructure & Blocker Resolution — pending.
3. Authentication & RBAC — pending.
4. Lead, Sale & Contract — pending.
5. Technical Workflow — pending.
6. Maintenance & Notifications — pending.
7. Full System Validation — pending.
8. Production Hardening — pending.
9. Final Release Review — pending.

The Supervisor will provide a file/API/migration/screen/test-specific implementation plan after reviewing discovery evidence. Do not begin source-code changes until a later directive authorizes them.

## Phase 0 acceptance checklist

Record evidence for each item; a checked item alone is not proof.

1. Verify branch, commit, and worktree.
2. Load relevant repository rules and documents.
3. Identify current BD and QT-KT-01 versions.
4. Verify Mobile, Web, Backend, and Database architecture.
5. Verify servers, Docker, and dependent services.
6. Verify the ADB device and installed apps.
7. Run baseline quality gates or record blockers.
8. Recheck historical QA-001, including GLASS-6 and MASONRY-4 when present.
9. Build the feature/status test matrix.
10. Determine current AI, FCM, deep-link, and call-center scope/evidence.
11. Record risks, bugs, and unresolved decisions.
12. Send SESSION_001_DISCOVERY_REPORT to the Supervisor.

## Cross-phase constraints

Preserve all uncommitted work. Do not open PostgreSQL publicly, disable firewall/authentication/RBAC, grant app-role superuser, modify real customer data, expose secrets, clear Android app data, self-approve a release, or push/release without approval. AI must not perform business decisions autonomously. Use server-side test-clock/scheduler mechanisms for reminder checks; changing phone time is not scheduler proof. Do not infer that Asterisk or other business requirements are out of scope.

## ML-SUP-002 — Phase 01 infrastructure and blocker resolution

Received 2026-12-29 after SESSION_001 review. Phase 00 is accepted as discovery evidence only; product acceptance is not granted. `SOURCE_MODIFICATION AUTHORIZED`; `QA deployment AUTHORIZED`; `PRODUCTION modification NOT AUTHORIZED`; `RELEASE NOT_READY`.

Authorized Phase 01 tasks:

1. Trace mobile endpoint resolution and make non-release builds fail closed; verify HTTP, uploads/downloads, WebSocket/external integrations, and QA/production DB isolation.
2. Update the current Android QA app in place, preserving package ID, signer and data. No downgrade, bypass or uninstall. If Android requires a human prompt, stop as `HUMAN_REQUIRED`.
3. Repair real QA worker-to-Ollama connectivity without internet exposure, mocks, model download or charge.
4. Inspect Git history, Docker, DB least privilege, APK, backend logs and Nginx TLS. Do not rotate production secrets in this phase; prepare a sourced rotation plan.
5. Format exactly the four previously identified Dart files and rerun tests.
6. Identify FCM, job/retry, deep-link, scheduler and Asterisk scope and actual availability. Do not use production Firebase credentials for QA.
7. Produce a source-backed P0/Q01–Q13 decision-impact table, reconcile claims versus BD/QT-KT-01, and explain all 46 blocked Draw.io pages.
8. Run the real-device UI smoke Admin → create Sale/Engineer → create synthetic Lead → assign Sale → Sale sees Lead, only after QA endpoint safety is proven.

Next checkpoint: SESSION_002_PHASE01_REPORT, then wait for an explicit Phase 02 directive. QT-KT-01 Draft 2 dated 2026-12-26 is a technical comparison baseline only; do not promote it to APPROVED. Preserve dirty worktree changes and report verification gaps.

## ML-SUP-002 review outcome

Received 2026-12-29 after SESSION_002_PHASE01. Phase 00: `ACCEPTED`. Phase 01: `PARTIAL_ACCEPTED`. Phase 02 — Auth, RBAC and E2E: in progress. Android E2E: `BLOCKED`. Production release: `NOT_READY`. The Supervisor requested `SESSION_003_IMPLEMENTATION_REPORT` for independent review and the next directive. Full recorded status: `SUPERVISOR_002_REVIEW.md`.

## ML-SUP-003 — Phase 02 continuation

Received 2026-12-29 in the dedicated Supervisor thread on the connected Android ChatGPT app. Phase 02 is in progress; Android E2E remains blocked; release remains `NOT_READY`.

- Authorized: scoped source changes, isolated local QA database writes/deployments, Flutter Web QA, and backend E2E.
- Prohibited: Android MetaLift install/update/uninstall, app-data mutation, and Android E2E; only read-only device inspection is allowed. Production writes/deployments and business-requirement overrides remain prohibited.
- Next checkpoint: send `SESSION_003_IMPLEMENTATION_REPORT.md` and wait for independent Supervisor review/next direction.
- Full recorded boundary: `DIRECTIVE_003.md`.

## Supervisor Review 003 — Phase 03 authorization

Received 2026-12-29 in the dedicated Supervisor thread after Session 003. No new directive ID was supplied. Session 003 is `PARTIAL_ACCEPTED`; Phase 02 Auth/RBAC is `PARTIAL_ACCEPTED`; Phase 03 Lead, Sale and Contract is `AUTHORIZED`. Android E2E remains `BLOCKED`; production release remains `NOT_READY`.

- Prioritize a cross-role business workflow instead of more isolated features.
- Do not add architecture without a sourced requirement. Verify current chat transport and real-time need against BD/design before considering WebSocket.
- Recheck the reported session-revocation UI result with a target that has an active session; `sessionsRevoked=0` was not evidence of live revocation.
- Continue on isolated Backend/PostgreSQL/Flutter Web while Android and remote production remain blocked.
- Full review and blocker disposition: `SUPERVISOR_003_REVIEW.md`.

## ML-SUP-004 — Phase 03 continuation

Received 2026-12-29 in the dedicated Supervisor thread on the connected Android ChatGPT app. Objective: complete the Lead → Sale → contract → Customer → technician workflow. Phase 03 is `IN_PROGRESS`; Android E2E is `BLOCKED`; production is `NOT_READY`; `SUPERVISOR_APPROVED: FALSE`.

- Continue scoped source changes and isolated local QA. Production modification/deployment remains prohibited; MetaLift Android install/update/uninstall, app-data mutation, and Android E2E remain prohibited. Read-only device inspection is allowed.
- Send `SESSION_004_IMPLEMENTATION_REPORT` for independent review and request the next directive.
- See the saved Supervisor message in `evidence/SESSION_004_SUPERVISOR_DIRECTIVE_ANDROID.png`.

## Supervisor Review 004

Received 2026-12-29 after Session 004 in the dedicated Android ChatGPT thread. Phase 00 is `ACCEPTED`; Phases 01, 02 and 03 are `PARTIAL_ACCEPTED`; Phase 04 — Technical Workflow & Maintenance is `AUTHORIZED`. Android E2E remains `BLOCKED`; production release remains `NOT_READY`.

- Session 004's contract approval, signing/photo confirmation, project creation, Customer address confirmation and Sale handover/Admin receipt are `PASS_REPORTED`.
- `ASSIGNMENT-001` is `FIXED_PENDING_VERIFICATION`: verify the current Web build, successfully assign a technician through Admin UI, and verify that technician receives the project. Do not close the defect before UI, API response and database state agree.
- The reported active-session revocation (`sessionsRevoked=1`, followed by 401s) is accepted as evidence of session revocation, but does not complete full Authentication/RBAC coverage.
- The optional-template fix is acceptable if the current API contract and BD confirm that a template is optional. The widget regression passes; Web E2E is pending.
- Review 004 and the authorized Phase 04 plan are recorded in `SUPERVISOR_004_REVIEW.md` and `DIRECTIVE_005.md`; screenshots are in `evidence/SESSION_004_SUPERVISOR_REVIEW_004_*.png`.

## ML-SUP-005 — Phase 04 technical workflow and maintenance

Received 2026-12-29. Execution mode: complete the project lifecycle. Primary objectives: verify Admin assignment fix, verify technician receipt, complete technical workflow, and validate maintenance cycle.

- Authorized: synthetic QA Admin provisioning/unlock via official mechanisms, scoped source changes, local QA database changes, QA deployment, Web E2E, backend E2E, and fixing reproducible in-scope defects.
- Prohibited: authentication bypass, Android package/data mutation, production writes/deployment, and business requirement overrides. Preserve existing changes and Supervisor communication.
- First action: establish a fresh valid Admin QA session. Next checkpoint: `SESSION_005_IMPLEMENTATION_REPORT`.

## ML-SUP-006 — Remaining workflows and local release candidate

- Received after Supervisor Review 005 on 2026-12-29.
- Authorizes autonomous QA work, read-only dev3 production preflight, local release-candidate builds, regression and owner handoff preparation.
- Prohibits dev3 source deployment and production migrations, restarts or secret rotation without separate approval.
- Android installation and protection bypass remain prohibited. Release remains `NOT_READY` until all gates and independent Supervisor approval are complete.
- Exact directive: `DIRECTIVE_006.md`.
- The full sequence, test cases and 16 acceptance items are in `DIRECTIVE_005.md`. Session 004's existing project, handover request and contract should be reused if still valid; do not reseed them unnecessarily.

## ML-SUP-007 and ML-SUP-007-A01 — real-device QA continuation

- Received 2026-12-29 through the dedicated Supervisor conversation. ML-SUP-007-A01 authorizes real-device QA E2E on the isolated `metalift-bd-qa` stack, synthetic QA workflow writes, scoped source fixes, compatible QA APK updates and regression loops.
- A01 supersedes ML-SUP-006's prior Android install block only for the compatible QA package. Preserve package/signer/app data, stop at Android protection prompts, and do not install production APKs or bypass Android controls.
- Do not use the exposed dev3 credential. Production writes/deployment remain unauthorized; SEC-001/SEC-002 and release `NOT_READY` remain active.
- Required coverage and acceptance are in `DIRECTIVE_007_A01.md`. Full 526-case matrix, isolated backup/restore and rollback, template-dependent technical workflow and independent Supervisor approval remain open.
- The user's 30-minute progress-report request remains active. Session 007's current evidence is in `SESSION_007_IMPLEMENTATION_REPORT.md`.

## ML-SUP-008 — Technical workflow unblocking and completion

- Received 2026-12-29 in the dedicated Supervisor conversation after Session 007 was marked `PARTIAL_ACCEPTED`.
- Authorizes QA-only installation-template seed/provisioning, synthetic Android workflow completion, scoped source fixes, QA test-clock/scheduling work, the three PostgreSQL-gated tests, and QA backup/restore and rollback rehearsals.
- Requires source-backed GLASS, MASONRY and periodic-maintenance templates with version, transition, form, role and branch behavior; do not present QT-KT-01 Draft 2 as production-approved.
- Allows rescheduling/creating synthetic survey appointments through UI or supported QA time mechanisms. Fake GPS, business-rule bypass and direct DB status edits are prohibited.
- Requires real-device QT-KT-01 01–16 coverage for both branches, BM-01–BM-11, payment, permission, photos, audit and exceptions; maintenance must satisfy inspection, handover and full-payment prerequisites. FCM delivery must remain a separate blocker if QA configuration is missing.
- SEC-001/SEC-002 remain blockers and the exposed secret must not be reused. Build artifacts after source changes but do not deploy production. Report unresolved BD decisions to the Project Owner.
- The Supervisor's checklist is stated as 0/13 but its 13 items were not included in the message. Do not infer them. Session 008 objective/acceptance and current gaps are recorded in `DIRECTIVE_008.md`.
- Production release remains `NOT_READY`; independent review of the full Session 007 report is still pending.
