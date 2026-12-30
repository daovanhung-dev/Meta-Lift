# SESSION_005 — QA build, BM-10 and maintenance evidence

Updated: 2026-12-29 09:17 Asia/Ho_Chi_Minh

## Final Flutter QA build

- Command: `flutter build web --debug --dart-define=METALIFT_QA_API_BASE_URL=http://127.0.0.1:5174`
- Result: PASS, 90.1 seconds.
- `mobile/build/web/main.dart.js`: 16,524,535 bytes, SHA-256 `19c5d9039abe46e2697bcd54dea24cd2fe767f1c2b3b9ed0bf48e93a5cbcf3fb`.
- The copies served by `127.0.0.1:5173` and the QA proxy `127.0.0.1:5174` match the build byte-for-byte. The compiled bundle contains `http://127.0.0.1:5174` and not `https://metalift.s2w.click`.
- Isolated Firefox ESR 153.9 loaded the new bundle. No uncaught page errors were observed. The 390x844 check is browser viewport emulation, not a physical Android result.

## BM-10 regression and persisted synthetic issue

- Source fix: required description/owner fields call `setState` on text change so the Save button recomputes enabled state.
- `flutter analyze`: PASS, no issues.
- Focused widget regression: PASS. It checks disabled-before-entry, enabled-after-both-required-fields, then the submitted endpoint and payload.
- Full `flutter test`: PASS, 48/48.
- Firefox UI: initial Save was disabled; actual keyboard entry of both required values enabled it. The browser automation `fill` shortcut did not model Flutter keyboard input reliably and was not treated as app behavior.
- UI POST: `POST /api/v1/sites/3d2bae78-4aee-4e7e-a0e3-81238e1729bf/workflow/issues` returned HTTP 201 (`ML-COM-000`). Issue ID `a2ffd098-288e-476c-a1a3-8a2598badcdf`; step 1, sequence 1; summary `QA synthetic BM-10 form validation; no physical defect reported.`; owner `QA test owner`; due `2027-01-05`; status `OPEN`; estimated cost and gap are null.
- Read-only query as `metalift_app` in `metalift-bd-qa` returned the same issue ID, site, summary, owner, due date and status. It remains open; no physical resolution was fabricated.
- Screenshots: `SESSION_005_BM10_FORM_ENABLED.png`, `SESSION_005_BM10_ISSUE_SAVED.png`, `SESSION_005_BM10_MOBILE_VIEWPORT.png`.

## Workflow gate evidence

- GLASS BM-01 form save returned HTTP 200 and persisted version 1 as `DRAFT`; no measurement or visit check was recorded.
- POST to `/sites/3d2bae78-4aee-4e7e-a0e3-81238e1729bf/workflow/assignments` returned HTTP 409 `ML-REQ-009`.
- POST to `/sites/3d2bae78-4aee-4e7e-a0e3-81238e1729bf/workflow/steps/1/complete` returned HTTP 409 `ML-REQ-009`.
- Source requires the contract to be signed and a confirmed deposit of at least 30,000,000 VND before the site-level technical assignment and step 1 can proceed. Read-only QA DB verification shows signed contract `cd448f20-0543-4c74-b9b3-a257a2d43f0e`, no confirmed receipt and no payment total. No DB write or gate override was made.
- The earlier Admin project-level assignment is separate: Sale handover request `0443ec4f-b7d3-4282-b6dc-de675c9ff95a` was assigned through the UI (201), persisted `ASSIGNED`, and the normal Technician session opened the project and details.

## Maintenance simulation

- Official QA worker `publish(db, now)` was run twice at `2027-04-25 09:00 Asia/Ho_Chi_Minh` in the isolated QA stack.
- Read-only DB query for that date: 10 `service_reminder_outbox` rows `SENT`; 10 distinct schedules; 10 linked unique `SERVICE_REMINDER` engineer notifications; 0 duplicate schedule reminders.
- The QA database currently contains 10 `COMPLETED` and 10 `SCHEDULED` service schedules from earlier synthetic data. These are not new schedules from the current GLASS project.
- No push-delivery rows are linked to those simulated reminders. The evidence is `NOTIFICATION_CREATED`; FCM delivery and automatic scheduler timing are not proven.

No credential, token, real customer data or production endpoint response is recorded in this file.
