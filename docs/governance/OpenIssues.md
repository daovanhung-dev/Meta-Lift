# Open Issues — Meta Lift V1.2

OPEN means the issue lacks authoritative evidence or a confirmed answer. Close an issue only after recording the decision source, approver and affected document updates. The absent Q&A records may exist elsewhere; their absence in this checkout does not establish that no decision was ever made.

## Issue register

| ID | Priority | Status | Issue |
|---|---|---|---|
| OI-QA-001 | P0 | RESOLVED | Q01–Q13 lịch sử được thay thế bằng quyết định chính thức tại `DEC-011` (`forms.md` Bảng 7, 2026-12-31). |
| OI-M01 | P0 | RESOLVED | Mô hình Lead → Quotation → ContractRequest → Contract → Project chốt tại `DEC-011`. |
| OI-M02 | P0 | RESOLVED | Quan hệ Project/Site/Workflow 16 bước QT-KT-01 chốt tại `DEC-011`. |
| OI-Q01 | P1 | RESOLVED | Cả Admin (tay/Excel) và Sale đều tạo Lead; khách tự đăng ký qua Admin duyệt (`DEC-011`, `DEC-014`). |
| OI-Q02 | P0 | RESOLVED | VoIP/ghi âm hoãn sang sau v1 (`DEC-015`, `docs/notes/VOIP_CALL_RECORDING_NOTE.md`); lưu trữ 5 năm (`DEC-011`). |
| OI-Q03 | P0 | RESOLVED | Tiêu chí AI Ollama trích dẫn nguyên văn và chỉ hỏi/chờ chỉ thị Admin chốt tại `DEC-011`. |
| OI-Q04 | P1 | RESOLVED | Ảnh ký HĐ JPEG/PNG ≤ 10MB idempotent, không ghi đè chốt tại `DEC-011`. |
| OI-Q05 | P0 | RESOLVED | Quy trình duyệt yêu cầu hợp đồng chốt tại `DEC-011`. |
| OI-Q06 | P1 | RESOLVED | Sale theo dõi tới khi Khách & KT xác nhận liên hệ thành công chốt tại `DEC-011`. |
| OI-Q07 | P0 | RESOLVED | Quy tắc nhắc lịch `Asia/Ho_Chi_Minh` (`D-3..D-1` khảo sát, `D-3..D-0` bảo trì lúc `09:00`) chốt tại `DEC-011`. |
| OI-Q08 | P0 | RESOLVED | GPS ≤ `50m`, ngoại lệ lý do + ảnh do Admin duyệt có audit chốt tại `DEC-011`. |
| OI-Q09 | P1 | RESOLVED | Đánh giá `1–5` sao 1 lần, không sửa/xóa sau khi gửi chốt tại `DEC-011`. |
| OI-Q10 | P0 | RESOLVED | Phê duyệt `QT-KT-01` v1, mẫu lắp đặt `QT-KT-01-V1` và 10/9 mục `BM-11` chốt tại `DEC-010`. |
| OI-Q11 | P0 | RESOLVED | Chu kỳ bảo trì mặc định `2 tháng/lần`, đổi lịch cần lý do ≥ 10 ký tự chốt tại `DEC-011`. |
| OI-Q12 | P0 | RESOLVED | AI chỉ hỏi và chờ chỉ thị Admin, không tự thực thi hành động chốt tại `DEC-011`. |
| OI-Q13 | P0 | RESOLVED | 4 vai trò gốc + 4 chức trách mở rộng, lưu trữ tối thiểu 5 năm chốt tại `DEC-011`. |
| OI-DOC-002 | P1 | RESOLVED | The initial scan found missing local link targets; the current validator must report zero. |
| OI-DOC-003 | P1 | RESOLVED | The original validator pinned absent paths, old hashes and fixed page counts; current checks use live inventory. |
| OI-DOC-004 | P1 | DEFERRED | Không coi render 46 trang Draw.io là điều kiện chặn Go-Live v1 (`DEC-012`); review song song sau. |
| OI-DOC-005 | P2 | OPEN | AD01/AD02 reference a template folder absent from this checkout. |

## OI-QA-001

**Priority:** P0 · **Status:** OPEN  
V1.1 cites Q01–Q13 answer/decision files, including Q03 and a confirmation sheet, but those files are not present in this checkout.

**Affected:** Basic Design, UC/AC/SD/Class, business rules, state model, API, database, RBAC, UI and tests.  
**Proposal:** retain inherited details as historical claims, mark provenance unverified, and avoid using them as approved requirements.  
**Needed to close:** provide authoritative question and answer records with approver/date, then reconcile each claim and affected artifact.

## OI-M01

**Priority:** P0 · **Status:** OPEN  
BD names a planned signing date, actual signing confirmation and photo; it does not define request/review, reject/correct, reschedule/cancel, photo validation or contract-to-project lifecycle.

**Affected:** REQ-B06, UC/AC/SD/Class, state matrix, logical dictionary and tests.  
**Proposal:** decide the lifecycle and evidence requirements before implementing/approving the model.  
**Needed to close:** confirm actors, events, guards, data ownership and exceptions; update all linked artifacts.

## OI-M02

**Priority:** P0 · **Status:** OPEN  
The unit of project progress and relationships among homeowner, contract, project, site, elevator, installation plan, milestone and checklist are not established.

**Affected:** handover, Class/state model, logical dictionary, API, database and installation tests.  
**Proposal:** select the progress-owning unit and cardinalities from business/technical authority.  
**Needed to close:** approved relationship/cardinality decision and synchronized model.

## OI-Q01

**Priority:** P1 · **Status:** OPEN  
BD says personnel provide customer data but does not identify the actor, source system, duplicate rule or Sale allocation/transfer flow.

**Affected:** REQ-A01, lead intake, RBAC, API and UI.  
**Proposal:** treat the intake actor and assignment policy as undefined.  
**Needed to close:** name source and responsible roles, validation, deduplication and ownership.

## OI-Q02

**Priority:** P0 · **Status:** OPEN  
BD mentions calls/messages and says recording may be possible for calls through the app. It does not define provider, recording consent, chat transport, evidence access or retention.

**Affected:** care, customer contact, privacy, architecture, API, UI, RBAC and tests.  
**Proposal:** do not treat native phone handoff or stored text as full in-app telephony/chat/recording.  
**Needed to close:** approve channel, consent, access, storage, retention and failure behavior.

## OI-Q03

**Priority:** P0 · **Status:** OPEN  
V1.1 attributes Sale evaluation criteria, weighting, thresholds and evidence rules to Q03, but its source record is absent.

**Affected:** REQ-B03–B05, Business Rules, UC/AC/SD/Class, AI API, data and tests.  
**Proposal:** retain those values only as unverified V1.1 claims; do not use them as acceptance thresholds.  
**Needed to close:** provide and approve Q03, including human review and model failure handling.

## OI-Q04

**Priority:** P1 · **Status:** OPEN  
BD requires a photo at signing but does not define valid image conditions, retry, replacement, access or deletion.

**Affected:** signing flow, media handling, RBAC, API and negative tests.  
**Proposal:** keep the evidence requirement while leaving acceptance details undefined.  
**Needed to close:** approve image conditions, retry/correction and evidence lifecycle.

## OI-Q05

**Priority:** P0 · **Status:** OPEN  
V1.1 claims a contract request approval flow and specific contract/project/site/elevator relationships; no authoritative Q05 record is available here.

**Affected:** ContractRequest/Contract/Project, requirements, state, API, database and handover flow.  
**Proposal:** treat the claimed approval and cardinalities as historical design statements only.  
**Needed to close:** verify each Q05 statement independently and update traceability.

## OI-Q06

**Priority:** P1 · **Status:** OPEN  
BD says Sale supports the customer until they can contact the technician, but does not define evidence of contact, reassignment or when Sale support ends.

**Affected:** REQ-C05/C06, handover, notification, RBAC and E2E.  
**Proposal:** keep the support obligation without inventing a closure event.  
**Needed to close:** approve confirmation event, evidence, reassignment and ownership behavior.

## OI-Q07

**Priority:** P0 · **Status:** OPEN  
BD requires a three-day daily reminder sequence but does not define sending hour, timezone, trigger boundary, rescheduling, cancellation, stale reminders, retry or deduplication.

**Affected:** REQ-D01/F01, scheduler, notification, APIs, state and tests.  
**Proposal:** preserve only the three-day/daily statement; do not infer exact instants.  
**Needed to close:** approve calendar semantics, recipient, delivery and failure policy.

## OI-Q08

**Priority:** P0 · **Status:** OPEN  
BD asks for location/site identification and directions but gives no reference coordinate, GPS accuracy, distance threshold, outage handling or override.

**Affected:** survey acceptance, privacy, UI/API, RBAC and field tests.  
**Proposal:** do not treat V1.1 distances or Admin override as approved.  
**Needed to close:** approve measurement semantics and exception/audit path with a qualified owner.

## OI-Q09

**Priority:** P1 · **Status:** OPEN  
BD asks customer to rate technician attitude after each visit but gives no scale, eligibility, response absence, edit or duplicate rule.

**Affected:** feedback UI/API, data, permission and tests.  
**Proposal:** keep the feedback request without inventing a rating model.  
**Needed to close:** approve scale, timing, edit/duplicate rules and non-response handling.

## OI-Q10

**Priority:** P0 · **Status:** OPEN  
BD refers to measurements, current condition, PIT, OH, construction reports and installation checklist items, but the approved forms and technical acceptance criteria are absent.

**Affected:** survey, construction, OH, installation, data, API and tests.  
**Proposal:** do not invent safety or engineering thresholds.  
**Needed to close:** provide approved technical forms/checklists and authorized acceptance rules.

## OI-Q11

**Priority:** P0 · **Status:** OPEN  
BD uses maintenance and warranty language but does not distinguish them or define schedule origin, coverage interval, completion or next event.

**Affected:** service entities, reminders, API/UI, state and E2E.  
**Proposal:** preserve the reminder statement and block service-state design.  
**Needed to close:** approve service definitions, source schedule and lifecycle.

## OI-Q12

**Priority:** P0 · **Status:** OPEN  
BD says AI reviews, notifies, asks Admin and waits for instruction. It does not define data scope, cadence, concurrency, wait expiry or allowed action after the instruction.

**Affected:** REQ-G01, AI service, notifications, RBAC, audit and tests.  
**Proposal:** do not grant autonomous action from the current statement.  
**Needed to close:** approve scope, trigger, authority, handling, audit and failure behavior.

## OI-Q13

**Priority:** P0 · **Status:** OPEN  
BD lists four roles but does not specify resource-level authorization, data scope, ownership, Admin tiers, export/delete, evidence access or audit/retention.

**Affected:** every protected API, data object, UI route and security test.  
**Proposal:** do not treat screen visibility or a role catalog as approved authorization.  
**Needed to close:** approve a resource/action/scope matrix and backend enforcement rules.

## OI-DOC-002

**Priority:** P1 · **Status:** RESOLVED  
The current documentation inventory is checked by the repository validator, including local files, directories and Markdown anchors. Closure evidence: [Verification Results](../verification/VerificationResults.json), check “Local Markdown links”.

## OI-DOC-003

**Priority:** P1 · **Status:** RESOLVED  
Validation now discovers current document and Draw.io files and compares paired UML inventories; it no longer relies on absent docs/bd.md, missing Q&A files or fixed historical hashes. Closure evidence: [validator](../../tools/metalift_docs/validate.py) and its tests.

## OI-DOC-004

**Priority:** P1 · **Status:** OPEN  
No Draw.io-compatible local renderer or visual inspection evidence is available in this workspace. LibreOffice is installed, but its headless conversion treated a `.drawio` file as a Writer document and exported XML text rather than rendering the diagram. XML validity is not a visual pass.

**Affected:** all V1.2 UML/state pages and release readiness.  
**Proposal:** keep each page BLOCKED until a reviewer renders it and records actual evidence.  
**Needed to close:** inspect every listed page in [Render Review](../verification/RenderReview.md), record renderer/version and review outcome.

## OI-DOC-005

**Priority:** P2 · **Status:** OPEN  
AD01 and AD02 refer to the create_dd_api template folder, but that path is absent from this checkout.

**Affected:** provenance and reproducibility of the two detailed API packages.  
**Proposal:** preserve the documented structure and remove dead hyperlinks; do not claim to have inspected a missing template.  
**Needed to close:** provide the template or record a durable local replacement and provenance.
