# PLAN_RESULT — API Detail Design AD01

## Kết quả

| Thuộc tính | Giá trị |
|---|---|
| Status | Draft — Needs Confirmation |
| API ID | AD01 |
| Output folder | AD01_lay_phien_va_quyen_admin_hien_tai/ |
| Method / endpoint | GET /api/v1/admin/session |
| Basis | DIRECT API contract; DERIVED data flow and physical mapping |
| Tables read | metalift.user_accounts (DDL candidate); logical Admin authorization context |
| Tables write | N/A — READ-ONLY API |
| Business code delta | Không có; dùng lại ML-COM-000, ML-AUTH-001–004, ML-REQ-004/010/011, ML-SYS-001–004 |
| Archive gate | N/A — không có archive bên ngoài trong phạm vi yêu cầu |
| Template fingerprint | SHA-256 aggregate df4d87f2f4acd4cadb9538fef24b5f8347f1c29b84bf8bcc24eab6b1013d6bec |

## Input manifest

| ID | Đường dẫn | Định dạng | In-scope | Trạng thái đọc | Mục đích | Trạng thái nguồn |
|---|---|---|---|---|---|---|
| S-01 | Yêu cầu người dùng: tạo DD API AD01 tại docs/dd/api | Prompt | Yes | Đã đọc | Mục tiêu, API ID, vị trí output | Chỉ thị hiện hành |
| S-02 | .agents/skills/create_dd_api/docs/dd/createDD_MARKDOWN_SKILL.md | Markdown | Yes | Đã đọc | Quy trình, cổng và deliverables DD | Skill dự án |
| S-03 | .agents/skills/create_dd_api/docs/dd/DD_API_Template_MD/ | 8 Markdown files | Yes | Đã đọc | Template cho 8 file DD | Template thực tế |
| S-04 | docs/lists/apis/admin.md | Markdown | Yes | Đã đọc phần AD01 và quy ước dùng chung | Endpoint, schema, quyền, ví dụ | Contract thiết kế Admin v1.2 |
| S-05 | docs/lists/core/requests.md | Markdown | Yes | Đã đọc phần header, method, query | Request headers và HTTP behavior | Chuẩn contract |
| S-06 | docs/lists/core/responses.md | Markdown | Yes | Đã đọc envelope, status, error types | Response envelope và HTTP status | Chuẩn contract |
| S-07 | docs/lists/core/business_codes.md | Markdown | Yes | Đã đối chiếu mã lỗi được dùng | Xác nhận mã và HTTP status | Chuẩn contract |
| S-08 | docs/bd.md | Markdown | Yes | Đã tìm các đoạn Admin liên quan | Giới hạn sự kiện nghiệp vụ được BD xác nhận | Nguồn nghiệp vụ chính thức; không định nghĩa RBAC phiên |
| S-09 | docs/diagrams/Class/MetaLift_ClassDiagram_v1.1.md | Markdown | Yes | Đã đọc Q13 và CL-01 | Truy vết mô hình logical user/role | Ứng viên rà soát, chưa phê duyệt |
| S-10 | infra/metalift_schema.sql | SQL | Yes | Đã đọc header và user_accounts | Đối chiếu mapping account profile | DDL ứng viên, chưa áp dụng |
| S-11 | docs/dd/api/ | Directory | Yes | Đã kiểm tra trước khi tạo | Output location | Ban đầu trống |

## API Requirement Matrix

| Requirement ID | Yêu cầu | Nguồn | DD section | Basis / status |
|---|---|---|---|---|
| REQ-01 | Endpoint là GET /api/v1/admin/session và không có body, path hoặc query field | Admin API v1.2, catalog và API 01 | 03, 05 | DIRECT |
| REQ-02 | Request dùng Bearer access token và Accept application/json | Admin API v1.2; core requests | 03, 05, 06 | DIRECT |
| REQ-03 | Caller phải có role Admin; authorization được kiểm tra ở server | Admin API v1.2, mục 2.2 | 02, 05, 06 | DIRECT |
| REQ-04 | Thành công trả HTTP 200, ML-COM-000 và AdminSession | Admin API v1.2; core responses | 04, 05 | DIRECT |
| REQ-05 | AdminSession có adminId, displayName, role, adminScope, managedSaleIds, permissions | Admin API v1.2, mục 4.1 và 4.8 | 04 | DIRECT |
| REQ-06 | adminScope là GLOBAL hoặc SALES_MANAGER; managedSaleIds rỗng với GLOBAL | Admin API v1.2, mục 4.1, 4.8 | 04, 05 | DIRECT |
| REQ-07 | permissions chỉ hỗ trợ giao diện; server vẫn kiểm tra từng request | Admin API v1.2, mục 2.2 và field mapping | 02, 04, 05 | DIRECT |
| REQ-08 | No mutation, transaction hoặc audit write cho GET | Core requests; endpoint contract | 02, 05, 07 | DIRECT |
| REQ-09 | Source vật lý cho scope và permissions chưa được chốt; không tạo bảng/cột giả | Class Diagram Q13; candidate DDL | 02, 04, 05, OPEN_QUESTIONS.md | OPEN; mapping được suy diễn ở mức logical |

## Request Usage Matrix

| Request field | Nguồn | Data Mapping step | Validate / usage | Response usage | Gap |
|---|---|---|---|---|---|
| Authorization | Header Authorization từ client | 0.1 | Bearer token; bắt buộc; xác minh session | Cung cấp principal hiện hành | Token claims chưa được định nghĩa |
| Accept | Header Accept từ client | 1 | Bắt buộc application/json | Định dạng response JSON | Không |
| X-Trace-Id | Header tùy chọn từ client | 4.1 | Nếu không có thì server sinh mã tương quan | traceId và response header X-Trace-Id | Không |
| Path parameters | N/A | N/A | Endpoint không có path parameter | N/A | Không |
| Query parameters | N/A | 1 | Endpoint không hỗ trợ query | N/A | Query lạ trả ML-REQ-004 theo core |
| Request body | N/A | N/A | GET không có body | N/A | Không |
| Content-Type | N/A | N/A | Không gửi vì không có body | N/A | Không |
| Idempotency-Key | N/A | N/A | Không yêu cầu với GET chỉ đọc | N/A | Không |

## Query Matrix

| Query ID | Mục đích | Type | Base table/view | Columns | JOIN | WHERE | ORDER / pagination | Result | Basis / gap |
|---|---|---|---|---|---|---|---|---|---|
| Q-01 | Đọc account profile của principal | SELECT candidate | metalift.user_accounts | id, display_name, role | N/A | id = principal.accountId | N/A | Một profile Admin | Physical schema candidate, chưa được áp dụng |
| Q-02 | Phân giải scope, Sale được giao và quyền hiệu lực | Authorization context evaluation | Logical context; physical source TBD | adminScope, managedSaleIds, permissions | Không suy ra JOIN vật lý | Gắn với principal Admin hiện hành | N/A | Current Admin authorization context | DERIVED; Q13 còn mở |

## Mutation Matrix

| Mutation ID | Operation | Target table | Record condition | Fields | Audit | Transaction | Failure behavior |
|---|---|---|---|---|---|---|---|
| N/A | N/A — READ-ONLY API | N/A | Không có | Không có | Không ghi | N/A | Theo error matrix |

## Response Source Matrix

| Response field | Type | Source type | Table/column hoặc generator | Data Mapping step | Transform | Null / empty rule | Gap |
|---|---|---|---|---|---|---|---|
| success | boolean | Constant | API processing result | 4.1 | true on success | Always present | None |
| businessCode | string | Constant | ML-COM-000 | 4.1 | Direct | Always present | None |
| message | string | Constant/localized message | Response layer | 4.1 | Vietnamese text | Always present | Exact wording may vary |
| data | object | Mapped resource | AdminSession | 4.1 | Object mapping | Present on success | None |
| meta | object | Constant | Empty object | 4.1 | {} | Always present | None |
| traceId | string | Request context / generator | X-Trace-Id or generated ID | 4.1 | Echo or generate | Always present | Generator implementation unspecified |
| errors | array | Constant | Empty array on success | 4.1 | [] | Always present | None |
| errors[].field | string or null | Error mapping | Request/authorization field or null | 4.2 | Set field path when applicable | Can be null | Common error envelope |
| errors[].code | string | Error mapping | Business code from 06_Error.md | 4.2 | Direct | Required | Must exist in core catalog |
| errors[].message | string | Error message layer | Localized error text | 4.2 | Vietnamese message | Required | Exact wording may vary |
| errors[].rejectedValue | any | Error mapping | Rejected input when safe | 4.2 | Omit if absent or sensitive | Optional | Never expose sensitive data |
| data.adminId | string | Candidate database field | metalift.user_accounts.id | 2.1 | Opaque string representation | Required, non-null | Physical table is candidate |
| data.displayName | string | Candidate database field | metalift.user_accounts.display_name | 2.1 | Direct | Required, non-null | Physical table is candidate |
| data.role | string literal | Candidate database field | metalift.user_accounts.role | 2.2 | ADMIN to Admin | Required, always Admin | Transform is DERIVED |
| data.adminScope | enum | Authorization context | Logical adminScope | 2.3 | GLOBAL or SALES_MANAGER | Required, non-null | Physical source OPEN |
| data.managedSaleIds | string[] | Authorization context | Logical managed Sale set | 2.3 | GLOBAL to []; manager to assigned Sale IDs | Required; [] for GLOBAL | Physical relation OPEN |
| data.permissions | string[] | Authorization policy | Effective permission set | 2.3 | Serialize current effective rights | Required; empty list only if policy returns none | Catalog and source OPEN |

## Basis, assumptions and conflicts

- DIRECT API contract values are documented as contract facts, not business-confirmed runtime behavior.
- BD mentions Admin receiving project handoff and AI requests, but does not specify session or detailed RBAC.
- Class Diagram V1.1 Q13 and CL-01 remain review candidates; detailed RBAC/login is unresolved.
- The DDL candidate has only id, display_name and role for user_accounts; it has no approved physical fields for scope, managed Sale assignments or permissions.
- The practical defaults are explicit: resolve the authenticated principal through the common auth service, map only existing candidate profile columns, derive rights from a logical authorization context, and fail closed rather than defaulting scope to GLOBAL.
- docs/lists/core/requests.md có dòng Nullable bị cắt tại dòng 72; AD01 không có body nên không dùng quy tắc đó. Nguồn được giữ nguyên ngoài phạm vi.

## Verification result

Pending completion of static checks recorded in VERIFICATION_REPORT.md.
