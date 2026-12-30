# Production status

Updated: 2026-12-29 12:51 Asia/Ho_Chi_Minh

Release status: `NOT_READY`. ML-SUP-008 conditionally authorizes QA-only template provisioning, real-device workflow completion, and isolated test/restore/rollback work. Production writes and deployment remain unauthorized. Independent Supervisor approval is FALSE.

| Gate | Status | Current evidence |
| --- | --- | --- |
| Business | BLOCKED / REVIEW_REQUIRED | V1.2 remains unapproved; Q&A provenance and lifecycle, privacy, RBAC, AI, GPS, scheduling and technical acceptance decisions remain open. QT-KT-01 is Draft 2 without an approver. |
| Mobile / Android | PARTIAL PASS ON QA DEVICE | QA APK 1.0.2/code 3 was updated in place on physical POCO C40; package, signer and installed APK checksum match. Admin, Sale, Customer and Technician synthetic steps are recorded in Session 007. Call-note submit returned 202; survey address is visible. Actual field check-in and the complete Android matrix remain incomplete. |
| Web | PARTIAL PASS FOR SESSION 005 LOCAL QA | Firefox verified Admin assignment, Technician receipt and BM-10 synthetic issue save. No Session 007 Web changes or production browser acceptance. |
| Backend and database | PASS FOR CURRENT LOCAL CHECKS; QA ONLY | Ruff, format, mypy and pytest passed (83 passed, 3 environment-gated skips). QA detail GET returned 200; phone UI conversation POST returned 202; both analysis operations and notification outbox results were reconciled. No production database activity. |
| Technical workflow | BLOCKED / PARTIAL | Technician received the synthetic project and created an initial survey schedule. Local QA has no active installation template or template-authoring UI; installation plan/checklist, QT-KT-01 forms/branches, inspection, payment-gated handover and maintenance continuation remain incomplete. The scheduled field visit is 2026-12-30, so no check-in, measurements or physical survey were claimed. |
| AI integration | PARTIAL / BUSINESS FLOW INCOMPLETE | Real QA worker processing and Sale-visible advice were verified on the phone. A Chinese model response exposed a language-quality defect; new results now use a Vietnamese fallback when CJK output is detected. Approved scoring, sentiment and business acceptance rules remain unresolved. |
| Notifications | PARTIAL / NOT CONFIGURED | Local notification inbox can be opened, but the new schedule's reminder delivery and push-open flow were not verified. QA FCM credentials/client pairing remain absent; no FCM send was attempted. |
| Infrastructure | LOCAL QA HEALTHY; PRODUCTION NOT RECHECKED | QA API returned HTTP 200 after scoped local container updates. No dev3 credential was reused and no remote operation was performed in Session 007. Session 006's read-only dev3 preflight remains historical evidence, not a current production health claim. |
| Credential incident | REVIEW_REQUIRED | SEC-001/SEC-002 remain open. No exposed dev3 credential was used during this session. |
| Release artifact and rollback | LOCAL QA BUILD ONLY | Updated QA APK checksum and signer match the installed device package. No production release, rollout or rollback rehearsal occurred. |
| Backup and restore | INCOMPLETE | Isolated QA backup/restore rehearsal has not been completed. No production rehearsal occurred. |
| Draw.io visual review | BLOCKED | 46/46 current candidate pages still lack render and reviewer evidence. |
| Supervisor review | ML-SUP-007-A01 ACTIVE | QA Android E2E is authorized; independent acceptance is not granted. Session 007 remains `PARTIAL_WITH_BLOCKERS`; release is `NOT_READY`. |

The historical 526-case matrix remains incomplete. Three database-gated tests were skipped by the latest ordinary pytest invocation; the same three had passed in the earlier isolated QA DB run. Session 007's exact current evidence and limits are in `SESSION_007_IMPLEMENTATION_REPORT.md`.
