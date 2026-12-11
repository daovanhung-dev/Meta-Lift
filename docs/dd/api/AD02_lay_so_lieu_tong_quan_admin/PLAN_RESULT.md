# PLAN_RESULT — API Detail Design AD02

## Kết quả

| Thuộc tính | Giá trị |
|---|---|
| Status | PARTIALLY COMPLETED — DD draft created; four physical counter sources remain `SOURCE_REQUIRED` |
| DD status | Draft — Needs Confirmation |
| API ID | AD02 |
| Output folder | AD02_lay_so_lieu_tong_quan_admin/ |
| Method / endpoint | `GET` `/api/v1/admin/overview` |
| Basis | `DIRECT` API contract; `DERIVED` mapping for pending project and AI instruction counts |
| Tables read | Candidate: `metalift.project_requests`, `metalift.technical_assignments`, `metalift.ai_instruction_requests`, `metalift.admin_instructions`; four logical sources require confirmation |
| Tables write | `N/A` — `READ-ONLY` API |
| Business code delta | Không có; dùng lại `ML-COM-000`, `ML-AUTH-001`–004, `ML-REQ-004`/010/011 và `ML-SYS-001`/002 |
| Archive gate | `N/A` — không có archive đầu vào trong phạm vi |
| Template fingerprint | ef4e457d840129719d47303e4cd326ac4637e65f02f27b44ec91f9e925bb402f; aggregate SHA-256 của 8 file template theo manifest đã sắp xếp |

Bản nháp được tạo theo lựa chọn đã chốt: ghi nhận các gap nguồn trong DD và tiếp tục, không đưa chúng vào OPEN_QUESTIONS.md vì chúng không chặn việc tạo bản nháp. API vẫn cần xác định đủ nguồn và trạng thái trước khi có thể chốt mapping triển khai.

## Input manifest

| ID | Đường dẫn / nguồn | Định dạng | In-scope | Trạng thái đọc | Mục đích | Trạng thái nguồn |
|---|---|---|---|---|---|---|
| S-01 | Yêu cầu người dùng: tạo DD API AD02 | Prompt | Yes | Đã đọc | Mục tiêu, API ID và vị trí deliverable | Chỉ thị hiện hành |
| S-02 | AGENTS.md, .agents/INDEX.md, docs/gui/init.md | Markdown | Yes | Đã đọc | Quy tắc nguồn, tuyến API và giới hạn trạng thái | Hướng dẫn checkout |
| S-03 | .agents/skills/create_dd_api/docs/dd/createDD_MARKDOWN_SKILL.md | Markdown | Yes | Đã đọc | Cổng DD, ma trận bắt buộc, cấu trúc report | Skill dự án; giữ nguyên thay đổi có sẵn |
| S-04 | .agents/skills/create_dd_api/docs/dd/DD_API_Template_MD/ | 8 Markdown files | Yes | Đã đọc cấu trúc và đối chiếu với gói AD01 | Template 8 sheet | Template thực tế |
| S-05 | docs/lists/apis/admin.md | Markdown | Yes | Đã đọc catalog, schema, field mappings, request và ví dụ API 02 | Endpoint, `GLOBAL` scope, `AdminOverview` | Contract thiết kế v1.2; không chứng minh runtime |
| S-06 | docs/lists/core/requests.md | Markdown | Yes | Đã đọc method/header/query conventions | Request shape | Chuẩn contract; có một dòng Nullable bị cắt, không áp dụng cho `GET` không body |
| S-07 | docs/lists/core/responses.md | Markdown | Yes | Đã đọc envelope, status và error conventions | Response mapping | Chuẩn contract |
| S-08 | docs/lists/core/business_codes.md | Markdown | Yes | Đã đối chiếu code được dùng | HTTP/business code mapping | Chuẩn contract |
| S-09 | docs/bd.md | Markdown | Yes | Đã đọc phạm vi liên quan hợp đồng, bàn giao, lịch, AI | Giới hạn sự kiện nghiệp vụ được BD xác nhận | Nguồn nghiệp vụ chính thức |
| S-10 | docs/diagrams/UC/MetaLift_UseCase_v1.1.md | Markdown | Yes | Đã đọc UC-B03, UC-C02/UC-C03, UC-G01 và nội dung liên quan | Truy vết Admin | Ứng viên rà soát, chưa phê duyệt |
| S-11 | docs/diagrams/AC/MetaLift_ActivityDiagram_v1.1.md | Markdown | Yes | Đã đọc AC-04, AC-07 và AC-10 liên quan | Luồng phân công, GPS và AI | Ứng viên rà soát, chưa phê duyệt |
| S-12 | docs/diagrams/Class/MetaLift_ClassDiagram_v1.1.md | Markdown | Yes | Đã đọc `ProjectRequest`, `AIInstructionRequest`, `Notification`, Q05/Q07/Q08/Q13 | Đối chiếu model logic | Ứng viên rà soát, chưa phê duyệt |
| S-13 | infra/metalift_schema.sql | SQL | Yes | Đã đọc `project_requests`, `technical_assignments`, AI instruction, location và notification tables | Đối chiếu nguồn vật lý ứng viên | DDL candidate; chưa áp dụng |
| S-14 | docs/dd/api/AD01_lay_phien_va_quyen_admin_hien_tai/ | Markdown | Yes | Đã đọc để giữ nhất quán trong batch Admin | Style, envelope, status | Deliverable AD01 có sẵn; giữ nguyên |
| S-15 | docs/dd/api/ và git status | Directory / Git | Yes | Đã kiểm tra trước khi ghi | Phát hiện file sẵn có và bảo toàn worktree | Có skill đã sửa và docs/dd chưa được track |
| S-16 | tools/metalift_docs/README.md | Markdown | Yes | Đã đọc | Xác định phạm vi validator/generator | Validator chỉ kiểm tra sơ đồ/modeling, không kiểm định DD API |

## API Requirement Matrix

| Requirement ID | Yêu cầu | Nguồn | DD section | Basis / status |
|---|---|---|---|---|
| REQ-01 | Endpoint là `GET` `/api/v1/admin/overview`; không có path, query hoặc body field | Admin API v1.2, catalog và API 02; core requests | 03, 05 | `DIRECT` |
| REQ-02 | Request được bảo vệ bằng Bearer token và yêu cầu `Accept` application/json | Admin API v1.2; core requests | 02, 03, 05, 06 | `DIRECT` |
| REQ-03 | Caller phải là Admin và có `adminScope` `GLOBAL` | Admin API v1.2, mục 2.2/3.1 và bảng tham số API 02 | 02, 05, 06 | `DIRECT` |
| REQ-04 | Thành công trả HTTP 200, `ML-COM-000` và `AdminOverview` | Admin API v1.2; core responses | 04, 05 | `DIRECT` |
| REQ-05 | `AdminOverview` có sáu counter integer bắt buộc và `asOf` `DateTime` bắt buộc | Admin API v1.2, mục 4.1/4.8 và API 02 | 04 | `DIRECT` contract |
| REQ-06 | Response là snapshot số liệu tại `asOf` | Admin API v1.2, request table và API 02 | 02, 04, 05 | `DIRECT`; snapshot isolation chưa xác định |
| REQ-07 | Không ghi dữ liệu, transaction hoặc audit write | HTTP `GET` convention và endpoint contract | 02, 05, 07 | `DIRECT` method semantics |
| REQ-08 | `pendingProjectRequests` được hiểu tạm là request đã submit chưa có assignment | Class Diagram CL-10/R-18; DDL candidate | 02, 04, 05 | `DERIVED`; cần xác nhận status/history semantics |
| REQ-09 | `waitingAIInstructionRequests` được hiểu tạm là request chưa có `AdminInstruction` | Class Diagram CL-34/CL-35/R-59; DDL candidate | 02, 04, 05 | `DERIVED`; cần xác nhận state/persistence |
| REQ-10 | Nguồn ContractRequest, `ScheduleChangeRequest`, LocationReview state và `Notification` read state chưa được mô hình hóa đầy đủ | BD, UC/AC/Class V1.1 và DDL candidate | 02, 04, 05 | `SOURCE_REQUIRED`; không tạo schema giả |
| REQ-11 | Error envelope và mã lỗi phải dùng chuẩn core hiện hành | Core responses và business_codes | 04, 05, 06 | `DIRECT` |

## Request Usage Matrix

| Request field | Nguồn | Data Mapping step | Validate / usage | Response usage | Gap |
|---|---|---|---|---|---|
| `Authorization` | Header từ client | 0.1 | Bearer token bắt buộc; xác minh caller | Principal và role/scope hiện hành | Cách giải mã token không thuộc AD02 |
| `Accept` | Header từ client | 1.1 | Phải cho phép application/json | Định dạng response JSON | Không |
| `X-Trace-Id` | Header tùy chọn từ client | 0.1, 4.1 | Nhận nếu có; nếu không tạo mã mới | `traceId` và response header | Cơ chế tạo mã chưa đặc tả |
| Path parameters | `N/A` | `N/A` | Endpoint không có path | `N/A` | Không |
| Query parameters | `N/A` | 1.2 | Không hỗ trợ; query lạ trả `ML-REQ-004` | `N/A` | Không |
| Request body | `N/A` | 1.2 | `GET` không nhận body | `N/A` | Không |
| `Content-Type` | `N/A` | 1.2 | Không gửi vì không có body | `N/A` | Không |
| `Idempotency-Key` | `N/A` | 1.2 | Không dùng cho `GET` chỉ đọc | `N/A` | Không |

## Query Matrix

| Query ID | Mục đích | Type | Base table/view | Columns / condition | JOIN | GROUP/HAVING | ORDER / pagination | Result variable | Basis / gap |
|---|---|---|---|---|---|---|---|---|---|
| `Q-01` | Đếm yêu cầu tạo hợp đồng đang chờ | COUNT | `SOURCE_REQUIRED` | Chưa xác định entity, cột trạng thái hoặc predicate | Chưa xác định | COUNT theo hàng đợi được duyệt | `N/A` | `pendingContractRequests` | Contract có field; Class/DDL không có `ContractCreationRequest` |
| `Q-02` | Đếm yêu cầu bàn giao đang chờ phân công | COUNT | `metalift.project_requests` AS pr (candidate) | Các điều kiện và từng cột được liệt kê riêng trong 05_Data_Mapping.md, mục 2.2–2.4 | NOT EXISTS `metalift.technical_assignments` AS ta | COUNT request rows | `N/A` | `pendingProjectRequests` | `DERIVED`; trạng thái phân công/current history chưa chốt |
| `Q-03` | Đếm yêu cầu đổi/hủy lịch đang chờ | COUNT | `SOURCE_REQUIRED` | Chưa xác định entity và trạng thái chờ duyệt | Chưa xác định | COUNT theo hàng đợi được duyệt | `N/A` | `pendingScheduleChangeRequests` | Q07 nêu Admin duyệt nhưng không có request model |
| `Q-04` | Đếm review ngoại lệ vị trí đang chờ | COUNT | `SOURCE_REQUIRED` | DDL có `LocationCheck` nhưng thiếu trạng thái review | Chưa xác định | COUNT theo hàng đợi được duyệt | `N/A` | `pendingLocationReviews` | Q08 có rule ngoại lệ nhưng không có trạng thái chờ/đã xử lý |
| `Q-05` | Đếm yêu cầu chỉ thị AI đang chờ | COUNT | `metalift.ai_instruction_requests` AS air (candidate) | Điều kiện và từng cột được liệt kê riêng trong 05_Data_Mapping.md, mục 2.2–2.4 | NOT EXISTS `metalift.admin_instructions` AS ai | COUNT request rows | `N/A` | `waitingAIInstructionRequests` | `DERIVED`; Class có `isWaiting()`, DDL relationship là proxy |
| `Q-06` | Đếm thông báo chưa đọc | COUNT | `SOURCE_REQUIRED` | Không có read marker/read_at | Chưa xác định | COUNT theo trạng thái đọc được duyệt | `N/A` | `unreadNotifications` | `Notification` schema thiếu trạng thái đọc |
| `Q-07` | Tạo thời điểm snapshot | System time | Lớp tổng hợp / clock source | Timestamp lúc tổng hợp | `N/A` | `N/A` | `N/A` | `asOf` | `DERIVED`; tính nhất quán snapshot chưa chốt |

## Mutation Matrix

| Mutation ID | Operation | Target table | Record condition | Fields | Value sources | Audit | Mapping file | Transaction | Failure behavior |
|---|---|---|---|---|---|---|---|---|---|
| `N/A` | `N/A` — `READ-ONLY` API | `N/A` | Không có | Không có | `N/A` | Không ghi | `N/A` | `N/A` | Theo 06_Error.md; không trả lỗi nguồn thành counter 0 |

## Response Source Matrix

| Response field | Type | Source type | Table/column hoặc generator | Data Mapping step | Transform | Null/empty rule | Gap |
|---|---|---|---|---|---|---|---|
| success | boolean | Constant | Kết quả xử lý API | 4.1 | true on success | Always present | None |
| `businessCode` | string | Constant | `ML-COM-000` | 4.1 | Direct | Always present | None |
| message | string | Response layer | Thông báo tiếng Việt | 4.1 | Localized text | Always present | Câu chữ chính xác không khóa |
| data | object | Mapped resource | `AdminOverview` | 4.1 | Object mapping | Có khi thành công | Counter sources có gap |
| meta | object | Constant | Empty object | 4.1 | {} | Always present | None |
| `traceId` | string | Request context / generator | `X-Trace-Id` hoặc ID do server tạo | 4.1 | Echo or generate | Always present | Generator unspecified |
| errors | array | Constant / error mapping | [] khi thành công; lỗi ở 4.2 | 4.1, 4.2 | Array mapping | [] on success | Theo common envelope |
| `errors[].field` | string or null | Error mapping | Request path hoặc null | 4.2 | Gắn path khi phù hợp | Có thể null | Common error envelope |
| `errors[].code` | string | Error mapping | Code từ 06_Error.md | 4.2 | Direct | Required | Core catalog |
| `errors[].message` | string | Error message layer | Thông báo lỗi tiếng Việt | 4.2 | Short localized message | Required | Không lộ chi tiết kỹ thuật |
| `errors[].rejectedValue` | any | Error mapping | Input bị từ chối nếu an toàn | 4.2 | Bỏ nếu không có/nhạy cảm | Optional | Không áp dụng cho lỗi hệ thống |
| `data.pendingContractRequests` | integer | `SOURCE_REQUIRED` | Nguồn yêu cầu hợp đồng chưa xác định | 2.1, 4.4 | Count trạng thái chờ duyệt | Required, non-null | Không có `ContractCreationRequest` mapping |
| `data.pendingProjectRequests` | integer | Candidate aggregate | `Q-02`; xem từng cột tại 05_Data_Mapping.md, mục 2.2 | 2.1, 2.5, 4.4 | Đếm submitted chưa có assignment | Required, non-null | `DERIVED`; cần xác nhận status/history |
| `data.pendingScheduleChangeRequests` | integer | `SOURCE_REQUIRED` | Nguồn yêu cầu đổi/hủy lịch chưa xác định | 2.1, 4.4 | Count yêu cầu còn chờ | Required, non-null | Q07 không cung cấp physical state |
| `data.pendingLocationReviews` | integer | `SOURCE_REQUIRED` | Nguồn trạng thái `LocationCheck` review chưa xác định | 2.1, 4.4 | Count ngoại lệ còn chờ Admin | Required, non-null | `LocationCheck` không có review state |
| `data.waitingAIInstructionRequests` | integer | Candidate aggregate | `Q-05`; xem từng cột tại 05_Data_Mapping.md, mục 2.2 | 2.1, 2.5, 4.4 | Đếm request chưa có `AdminInstruction` | Required, non-null | `DERIVED`; cần xác nhận lifecycle |
| `data.unreadNotifications` | integer | `SOURCE_REQUIRED` | Nguồn trạng thái `Notification` read chưa xác định | 2.1, 4.4 | Count thông báo chưa đọc | Required, non-null | DDL và Class thiếu read marker |
| `data.asOf` | `DateTime` | System clock / aggregator | Timestamp tạo snapshot | 2.1, 4.4 | ISO 8601 có offset | Required, non-null | Snapshot consistency chưa đặc tả |

## Basis, assumptions and conflicts

- Contract Admin v1.2 là nguồn trực tiếp cho endpoint, quyền `GLOBAL`, response fields và ví dụ. Đây là contract thiết kế, không phải bằng chứng runtime.
- API traceability nêu UC-B03, UC-C03, UC-G01 và AC-04/AC-10; các sơ đồ V1.1 là ứng viên rà soát, chưa phê duyệt.
- Pending project requests được hiểu là `ProjectRequest` đã submit nhưng chưa có `TechnicalAssignment`; DDL không lưu trạng thái pending/current assignment. Phép đếm chỉ là `DERIVED`.
- AI requests đang chờ được hiểu là `AIInstructionRequest` chưa có `AdminInstruction`; class method `isWaiting()` hỗ trợ ý nghĩa logic, còn DDL proxy chưa được phê duyệt.
- Không có `ContractCreationRequest` hoặc `ScheduleChangeRequest` trong Class/DDL candidate.
- `LocationCheck` không có cờ review đã xử lý; `Notification` không có cờ/thời điểm đã đọc. Không tạo cột hoặc bảng giả.
- DDL chưa áp dụng; không suy ra hành vi runtime, cache, transaction isolation, SLA hay lỗi triển khai.
- Template fingerprint và các kiểm tra tĩnh được ghi trong [VERIFICATION_REPORT.md](./VERIFICATION_REPORT.md).

## Verification result

Các kiểm tra cấu trúc, liên kết, JSON, business code, ma trận và giới hạn phạm vi được ghi trong [VERIFICATION_REPORT.md](./VERIFICATION_REPORT.md). Không chạy API, ứng dụng, generator hoặc validator Draw.io.
