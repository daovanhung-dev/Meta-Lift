# META LIFT — SESSION 007 IMPLEMENTATION REPORT

Updated: 2026-12-29 12:49 Asia/Ho_Chi_Minh  
Directive: ML-SUP-007 and ML-SUP-007-A01  
State: PARTIAL_WITH_BLOCKERS  
Release: NOT_READY  
Production deployment: NOT_AUTHORIZED

## Scope and environment

- Work stayed on the existing `develop` worktree at `ec1d49c683091ae0b10f1f4069818e75fdb91eda`. Pre-existing user changes were preserved.
- QA used synthetic records and the isolated local `metalift-bd-qa` stack at API port 8002. The QA API returned HTTP 200 after each targeted restart. No dev3 operation, production database write, migration, production deployment, or production APK install occurred.
- The Android target is physical POCO C40, Android 11, serial `12b304f9`. The app was updated in place with the same package, signer and version; no uninstall or app-data clear was performed.

## Android candidate and installation

| Item | Verified value |
| --- | --- |
| Package | `com.metalift.metalift_mobile.qa` |
| Version | 1.0.2 / code 3 |
| QA endpoint | `http://127.0.0.1:8002` via `adb reverse tcp:8002 tcp:8002` |
| Debug signer SHA-256 | `c6eebd815122428460498eb9b79bab368ec724ea283c44cecd8f4dcf49c7516f` |
| Candidate APK SHA-256 | `0ff7265296b0b2e751878d933f0db827e34b4ad94f470b67c9534878b6d970a5` |
| Installed APK SHA-256 | `0ff7265296b0b2e751878d933f0db827e34b4ad94f470b67c9534878b6d970a5` |

The APK was built with `APP_ENV=test` and the explicit QA loopback URL, installed with `adb install -r`, opened, and used to sign in as the synthetic Technician and Sale accounts. Android's local app data remained in place. This verifies the QA installation and app-to-QA route, not a production install.

## Workflows verified on the device

The following synthetic lifecycle was driven through the phone UI and reconciled to QA HTTP/DB evidence:

1. Admin created a Lead and Sale account, assigned the Lead to Sale, and Sale opened the assigned Lead.
2. Sale created a contract request; Admin approved it. Sale scheduled signing, captured and uploaded a synthetic QA photo, and confirmed signing. The QA contract reached `SIGNED`; signing record reached `CONFIRMED`.
3. Sale linked a Customer account to the project. Customer completed first login/password change and confirmed the project address.
4. Sale submitted a project handover request. Admin assigned and then replaced the Technician through the app. The Technician signed in and saw the assigned project.
5. Technician created an initial-survey schedule through the app for 2026-12-30 11:59 Asia/Ho_Chi_Minh. Schedule detail and check-in screens both display the synthetic site address after the fix below. The detail GET returned HTTP 200.
6. The call-note action was initially rejected with HTTP 422. After the timestamp fix, Sale submitted a synthetic note through the phone UI; POST returned HTTP 202. QA DB contains one `CALL/PHONE` conversation, one analysis operation, and one outbox row. The earlier rejected attempts created no conversation rows.
7. A second synthetic Sale note was submitted through the phone UI after the QA worker language guard was deployed. The outbox reached `PUBLISHED`, analysis and communication reached `SUCCEEDED`, and the phone inbox displayed a Vietnamese care-insight notification. The earlier Chinese QA notification remains unchanged and unread.

Evidence image: `evidence/SESSION_007_ANDROID_SURVEY_ADDRESS.png`.

## Defects fixed and regression evidence

### QA-SURVEY-ADDRESS-001 — survey location omitted from schedule detail

`GET /engineer/visit-schedules/{scheduleId}` joined the site table but did not return its address. The Technician detail/check-in screens therefore had no destination address even though the synthetic QA site had one.

- Added `siteAddress` to the schedule-detail query.
- Updated the mobile screen to use that field when the nested site object is absent, display the address once, and use it for map navigation when coordinates are unavailable.
- Rebuilt and updated the QA app. The real device shows `QA Android address 2026` and the directions action on the check-in screen.
- The synthetic schedule remains `SCHEDULED`; no `SiteVisit` was created and the QA DB count for that schedule is 0.

### SALE-CLOCK-SKEW-001 — call-note timestamp rejected

A request captured through the phone UI had valid `CALL`, `PHONE`, and non-empty `contentText`, but the device timestamp was slightly ahead of the API clock. The strict future check returned a root-level HTTP 422.

- Added the immutable shared `Settings.constants.client_clock_skew_tolerance_seconds = 30` value.
- Conversation timestamps no more than 30 seconds ahead of server time are normalized to server receipt time; timestamps farther ahead remain invalid.
- Reused the same constant for signing-photo timestamp validation, preserving its existing 30-second tolerance.
- Added a Sale regression test for accepted-and-normalized small skew and rejection beyond the limit.
- Replayed the same workflow through the phone UI. API returned HTTP 202 and DB/outbox reconciliation passed.

The local QA container received only the affected source modules and was restarted. Source/container SHA-256 matched for each copied module. The temporary request-shape diagnostic proxy was stopped and `adb reverse` was restored to direct QA port 8002.

### SALE-INSIGHT-LANGUAGE-001 — AI advice returned Chinese in the Vietnamese app

The real QA worker completed analysis, but its model returned `请提供更多的信息以进行准确的预测。` despite the Vietnamese prompt. The text was stored as the Sale notification body and shown in the phone inbox.

- Added a narrow CJK output guard in the worker. CJK advice is replaced with a conservative Vietnamese next-step prompt that does not assert customer facts; valid Vietnamese advice is preserved and empty advice still fails for retry.
- Added regressions for Chinese replacement, Vietnamese preservation, and empty advice rejection. The worker source was copied only into `metalift-bd-qa-worker-1`, syntax-checked, restarted, and verified by matching source/container SHA-256 `cfd597a473d15e94f187451e0f06dead002d7dfc385153125f756aa109dc9f5b`.
- Submitted a new synthetic care note through the physical Sale UI. The worker completed analysis; QA DB showed `PUBLISHED`/`SUCCEEDED`, and the real phone inbox displayed the Vietnamese fallback. The older notification was not rewritten or marked read.

## Verification gates

| Gate | Result |
| --- | --- |
| Flutter analyze | PASS — no issues |
| Flutter tests | PASS — 48/48 |
| QA Android debug build | PASS; exact installed APK checksum verified |
| Backend Ruff | PASS |
| Backend Ruff format check | PASS — 393 files formatted |
| Backend mypy | PASS — 371 source files |
| Backend pytest after fixes | PASS — 83 passed, 3 environment-gated skips (86 total) |
| Sale regression test module | PASS — 6/6 |
| Worker language regressions | PASS — Chinese fallback, Vietnamese preservation, empty-output rejection |
| QA API readiness after update | PASS — HTTP 200 |
| Schedule detail via physical app | PASS — HTTP 200 and address visible |
| Call-note via physical app | PASS — HTTP 202; conversation/operation/outbox reconciled |
| AI advice via physical app | PASS for this output — worker completed; Vietnamese notification visible on the phone |

The three skipped cases remain `test_signed_project[GLASS-6]`, `test_signed_project[MASONRY-4]`, and `test_push_triggers_enqueue_only_active_devices`; they require `METALIFT_QA_DB` and/or `METALIFT_QA_APP`. These same three cases passed in the earlier isolated QA DB run recorded for Session 007 before the current source fix. They were not rerun with those variables after the fix.

## Remaining blockers and unverified areas

- The survey schedule is for tomorrow. No real-site visit, GPS check-in, measurement, or survey photo was performed. The synthetic address is not an actual destination; the map action was not opened externally.
- The installation-template API remains empty and no template-authoring UI was found. No installation plan/checklist is available, so QT-KT-01, BM-01–BM-11, GLASS/MASONRY branches, inspection, payment-gated handover and maintenance continuation remain incomplete.
- File import, chat exchange, push delivery, deep links, offline recovery, foreground/background notification behavior, denied GPS permission, reminder timing, and app-to-Admin notification checks remain incomplete. FCM QA credentials/client pairing are not configured.
- AI language handling is fixed for new worker results, but the previous QA notification still contains Chinese and was retained unread. Approved AI scoring, sentiment and business acceptance rules remain incomplete.
- The historical 526-case matrix has not been fully reclassified or rerun. Backup/restore and rollback rehearsals remain outstanding.
- SEC-001/SEC-002 remain open. No exposed dev3 credential was reused. Production gates and Supervisor acceptance remain open; release is `NOT_READY`.

## Source and safety boundary

Session 007 changed the schedule-detail SQL, survey/check-in screen, shared backend constants, Sale conversation validation, signing-photo timestamp validator, AI worker output guard, and related regression tests. It also updated Session 007 status documents. All unrelated worktree edits remain preserved. No production source, service, data, or secret was changed.
