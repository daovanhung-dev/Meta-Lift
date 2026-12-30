# ML-SUP-008 — Technical workflow unblocking and completion

Received 2026-12-29 in the dedicated ChatGPT Supervisor conversation “META LIFT — SUPERVISOR REVIEW 007”, after Session 007 was marked `PARTIAL_ACCEPTED`. This directive authorizes continued work in isolated QA. It does not authorize production changes or release.

## Mission

Complete the technical workflow from installation-template provisioning through the QT-KT-01 lifecycle and maintenance, while preserving synthetic-data boundaries and reporting all gaps.

## TASK 08.01 — Provision installation templates in QA

First identify the exact cause of the empty template list by tracing schema, service, API, migrations, permissions/lifecycle and Android UI. Check whether an official API or CLI can create templates and prefer it. If there is no suitable seed, QA template seed/provisioning is authorized from source-backed technical material for:

- `GLASS` — glass elevator workflow.
- `MASONRY` — masonry-shaft workflow.
- Periodic maintenance workflow.

Represent version, transition conditions, forms, execution roles and applicable branches using the current data model. QT-KT-01 is still a draft technical baseline and must not be presented as a production-approved template.

Acceptance: GLASS and MASONRY templates exist in QA, appear in the Android app, can be selected or linked according to the existing workflow, repeated provisioning is idempotent, existing templates/projects are not overwritten, and regression tests cover the behavior.

## TASK 08.02 — Test survey scheduling and check-in safely

Use the highest valid option available: reschedule the existing synthetic survey through UI, create another current-time synthetic survey through UI, or use the supported QA backend test clock. Test GPS at a suitable QA location if possible. Never fake GPS and claim field success, bypass business time rules, or edit DB status directly. Separate integration evidence from real-location evidence when necessary and continue independent work.

## TASK 08.03 — Complete QT-KT-01 on the real Android device

Continue after template provisioning. Cover steps 01–16 and both GLASS/MASONRY branches, BM-01 through BM-11, payment gates, authorization, photos, audit history and exceptions. Implement missing APIs, screens or business logic when supported by clear requirements and current source/design. All QA documents, payments and inspection results must be visibly synthetic and must not imply a real construction or payment event.

## TASK 08.04 — Complete maintenance and scheduler QA

Test the two-month cycle, schedule creation, reminders, maintenance receipt, BM-11 completion, BM-10 exception handling and the next schedule. QT-KT-01 requires a passing inspection, handover and full payment before maintenance transfer. Verify idempotency, timezone behavior, repeated scheduler execution and transaction rollback. If FCM remains unavailable, report `FCM_DELIVERY_BLOCKED` separately from in-app notification behavior.

## TASK 08.05 — Independent remaining work

- Update the 526-case matrix from observed evidence only.
- Run the three environment-gated tests with PostgreSQL QA and required test configuration.
- Rehearse backup/restore and rollback in an isolated QA target.
- Keep SEC-001 and SEC-002 blocked until verified; continue the rotation plan without reusing the exposed secret.
- Rebuild release artifacts after source changes; this is artifact preparation, not production deployment or acceptance.
- Compile open BD decisions for the Project Owner.
- Test FCM only if approved QA configuration is available.

## Guardrails and acceptance status

- Session 008 checklist is reported as 0/13; the Supervisor message did not enumerate those thirteen items, so do not invent them. Maintain source-backed task-level evidence and request the detailed checklist when needed for final acceptance.
- Do not change production data/services, bypass GPS, skip business gates, or represent synthetic QA records as real events.
- The Supervisor has not independently verified the full Session 007 report. `PARTIAL_ACCEPTED` is conditional, not release approval.
- Production release remains `NOT_READY` until all required evidence and independent approval exist.
