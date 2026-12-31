# META LIFT — Đặc tả API Admin

**DocID:** ML-API-ADMIN-01 · **Phiên bản:** 1.3

**Trạng thái:** Tài liệu chuẩn API Admin  

**Ngày:** 2026-12-24

**Căn cứ nghiệp vụ:** [`docs/bd/0.bd.md`](../../bd/0.bd.md); UC, AC, Class Diagram và Sequence Diagram V1.1 trong [`docs/diagrams/`](../../diagrams/)

## 1. Mục tiêu và phạm vi

Tài liệu này xác định giao diện REST API phục vụ các nghiệp vụ của Admin Meta Lift: tổng quan công việc, giám sát hoạt động Sale trong phạm vi được giao, duyệt yêu cầu tạo hợp đồng, phân công kỹ thuật, xử lý đổi/hủy lịch, duyệt ngoại lệ GPS, xem đánh giá khách hàng, quản lý thông báo và trả lời yêu cầu chỉ thị của AI.

API quản trị đọc dữ liệu phát sinh từ các luồng Sale, Kỹ thuật và Khách hàng; các API tạo dữ liệu ở những vai trò đó thuộc tài liệu API tương ứng. Việc duyệt yêu cầu tạo hợp đồng là một luồng riêng, không phải bước duyệt yêu cầu bàn giao dự án.

Các quyết định thiết kế suy diễn trong tài liệu này là mặc định triển khai chính thức cho API Admin. Chuẩn response, request và business code dùng chung được định nghĩa tại [`responses.md`](../core/responses.md), [`requests.md`](../core/requests.md) và [`business_codes.md`](../core/business_codes.md).

## 2. Quy ước API chung

### 2.1. Giao thức và kiểu dữ liệu

| Quy ước | Giá trị |
|---|---|
| Giao thức | HTTPS, REST, JSON UTF-8 |
| Base path | `/api/v1` |
| Định danh | Chuỗi opaque do server cấp; client không suy diễn định dạng hoặc thứ tự |
| Ngày | `YYYY-MM-DD` |
| Thời điểm | ISO 8601 có offset, ví dụ `2026-12-05T09:30:00+07:00`; lưu chuẩn UTC và hiển thị theo `Asia/Ho_Chi_Minh` |
| Phân trang | `page` mặc định `1`; `pageSize` mặc định `20`, tối đa `100`; sắp xếp mặc định theo `createdAt` giảm dần |
| Tiền tệ | Không áp dụng trong phạm vi API Admin này |

Các API danh sách nhận `page` và `pageSize`. Bộ lọc riêng của từng API được nêu trong bảng danh mục. `from` và `to` là thời điểm ISO 8601 có offset và bao gồm cả hai biên.

### 2.2. Xác thực và phạm vi quyền

- Mọi endpoint yêu cầu `Authorization: Bearer <accessToken>` do dịch vụ xác thực chung của Meta Lift cấp. API đăng nhập, cấp mới token và thu hồi tài khoản không thuộc miền API Admin.
- Người gọi phải có `role=Admin`. `adminScope=GLOBAL` được thao tác trên toàn hệ thống; `adminScope=SALES_MANAGER` chỉ dùng API phiên và giám sát Sale thuộc `managedSaleIds`. Các API tổng quan, dự án, hợp đồng, lịch, GPS, phản hồi khách, thông báo và AI yêu cầu `adminScope=GLOBAL`.
- Admin Sale ngoài phạm vi được giao nhận `403 ML-AUTH-005`; endpoint yêu cầu quyền Admin toàn cục nhưng caller không có quyền nhận `403 ML-AUTH-004`. Quyền được kiểm tra ở server cho từng request; giá trị `permissions` trong phiên chỉ hỗ trợ giao diện và không thay thế kiểm tra quyền.
- Các API chỉ đọc đánh giá buổi làm việc không cho phép cập nhật hoặc xóa đánh giá. Mỗi đánh giá vẫn thuộc khách hàng và SiteVisit tương ứng.

### 2.3. Request và Response dùng chung

Mọi API dưới đây dùng envelope, HTTP status và error body tại [`responses.md`](../core/responses.md). Path/query/body, headers, phân trang, thời gian và retry theo [`requests.md`](../core/requests.md). API đọc trả `ML-COM-000`; API tạo trả `ML-COM-001`, trừ khi bảng API chỉ định business code kết quả theo miền. Mọi response có `traceId` và `errors`; danh sách có `meta.pagination`.

Mọi thao tác ghi tạo audit event bất biến gồm `actorId`, `actorRole`, `action`, `entityType`, `entityId`, `occurredAt` và `reason` nếu có. Các thao tác quyết định chỉ thực hiện khi bản ghi đang ở trạng thái chờ; gửi lại quyết định trên bản ghi đã xử lý trả `409 ML-RESOURCE-003` hoặc mã lỗi domain cụ thể trong [`business_codes.md`](../core/business_codes.md).

## 3. Danh mục API

Trong cột **Request**, `Path` là tham số đường dẫn, `Query` là tham số truy vấn và `Body` là JSON gửi lên. `—` nghĩa là không có body. Các cấu trúc được đặt tên tại mục 4.

### 3.1. Phiên Admin và tổng quan

| STT | Tên API | Endpoint | Response | Request | Mục đích của API |
|---:|---|---|---|---|---|
| 1 | Lấy phiên và quyền Admin hiện tại | `GET /api/v1/admin/session` | `200 · ML-COM-000 · AdminSession` | Không có body | Trả về tài khoản, cấp quản trị, phạm vi Sale được giao và quyền hiệu lực để giao diện dựng đúng chức năng. Truy vết: Q01, Q13, CL-01. |
| 2 | Lấy số liệu tổng quan Admin | `GET /api/v1/admin/overview` | `200 · ML-COM-000 · AdminOverview` | — | Hiển thị số yêu cầu đang chờ ở từng hàng đợi điều hành, số chỉ thị AI chưa trả lời và thông báo chưa đọc. Truy vết: UC-B03, UC-C03, UC-G01; AC-04, AC-10. |

### 3.2. Giám sát Sale

| STT | Tên API | Endpoint | Response | Request | Mục đích của API |
|---:|---|---|---|---|---|
| 3 | Danh sách Sale trong phạm vi quản lý | `GET /api/v1/admin/sales` | `200 · ML-COM-000 · Page<SaleSummary>` | `Query: q?, page?, pageSize?` | Tìm Sale và xem tóm tắt số hồ sơ, đánh giá chăm sóc, điểm trung bình và phân bố tiềm năng. Admin Sale chỉ nhận dữ liệu Sale thuộc phạm vi được giao. Truy vết: BD B.1–B.4; Q01, Q03, Q13. |
| 4 | Danh sách đánh giá chăm sóc của Sale | `GET /api/v1/admin/sales/{saleId}/care-evaluations` | `200 · ML-COM-000 · Page<CareEvaluation>` | `Path: saleId`; `Query: leadId?, from?, to?, page?, pageSize?` | Kiểm tra điểm chăm sóc và bằng chứng gắn với từng tiêu chí; API chỉ đọc dữ liệu đánh giá. Truy vết: UC-B06, AC-02.04, CL-06. |

### 3.3. Duyệt yêu cầu tạo hợp đồng

| STT | Tên API | Endpoint | Response | Request | Mục đích của API |
|---:|---|---|---|---|---|
| 5 | Danh sách yêu cầu tạo hợp đồng | `GET /api/v1/admin/contract-creation-requests` | `200 · ML-COM-000 · Page<ContractRequestSummary>` | `Query: status?, saleId?, q?, from?, to?, page?, pageSize?` | Đưa yêu cầu Sale gửi vào hàng đợi duyệt; mặc định chỉ trả yêu cầu `PENDING`. Truy vết: UC-B03, AC-03, Q05. |
| 6 | Chi tiết yêu cầu tạo hợp đồng | `GET /api/v1/admin/contract-creation-requests/{requestId}` | `200 · ML-COM-000 · ContractRequest` | `Path: requestId` | Xem dữ liệu khách và dịch vụ cần thiết trước khi ra quyết định. CCCD đầy đủ chỉ trả về ở endpoint chi tiết cho Admin có quyền. Truy vết: UC-B03, CL-03. |
| 7 | Ra quyết định cho yêu cầu tạo hợp đồng | `POST /api/v1/admin/contract-creation-requests/{requestId}/decision` | `200 · ML-CONTRACT-001/002/003 · ContractRequestDecisionResult` | `Path: requestId`; `Body: ContractDecisionRequest` | Duyệt, từ chối hoặc yêu cầu Sale bổ sung. Chỉ trạng thái `APPROVED` mới cho phép Sale lập lịch ký; thao tác này không duyệt ProjectRequest. Truy vết: UC-B03, AC-03.01, SD-03 tiền điều kiện. |

### 3.4. Dự án và phân công kỹ thuật

| STT | Tên API | Endpoint | Response | Request | Mục đích của API |
|---:|---|---|---|---|---|
| 8 | Danh sách dự án | `GET /api/v1/admin/projects` | `200 · ML-COM-000 · Page<ProjectSummary>` | `Query: q?, stage?, saleId?, technicianId?, page?, pageSize?` | Tìm dự án, công trình, Sale phụ trách, kỹ thuật hiện tại và lịch sắp tới để điều hành. Truy vết: CL-09, CL-12, CL-15, CL-16; Q13. |
| 9 | Chi tiết dự án | `GET /api/v1/admin/projects/{projectId}` | `200 · ML-COM-000 · AdminProjectDetail` | `Path: projectId` | Xem thông tin dự án, chủ nhà, công trình, yêu cầu bàn giao, phân công hiện tại và lịch sử phân công. Truy vết: UC-C02, UC-C03, SD-04, CL-09–CL-16. |
| 10 | Hàng đợi yêu cầu bàn giao dự án | `GET /api/v1/admin/project-requests` | `200 · ML-COM-000 · Page<ProjectRequestSummary>` | `Query: status?, saleId?, q?, from?, to?, page?, pageSize?` | Xem các yêu cầu bàn giao do Sale gửi; mặc định lọc trạng thái `SUBMITTED`. Yêu cầu được phân công không cần thêm bước duyệt. Truy vết: UC-C02, UC-C03, AC-04.04–AC-04.05. |
| 11 | Chi tiết yêu cầu bàn giao | `GET /api/v1/admin/project-requests/{requestId}` | `200 · ML-COM-000 · ProjectRequest` | `Path: requestId` | Xem hồ sơ chủ nhà đủ chi tiết để lựa chọn kỹ thuật. Truy vết: UC-C02, SD-04.05–SD-04.07, CL-10. |
| 12 | Danh sách kỹ thuật có thể phân công | `GET /api/v1/admin/technicians` | `200 · ML-COM-000 · Page<TechnicianOption>` | `Query: q?, page?, pageSize?` | Tra cứu tài khoản có vai trò Kỹ thuật để chọn người phụ trách; API không tự chọn nhân sự. Truy vết: UC-C03, SD-04.07, CL-01, CL-12. |
| 13 | Phân công hoặc thay đổi kỹ thuật | `POST /api/v1/admin/project-requests/{requestId}/assignments` | `201 · ML-ASSIGN-001/002 · AssignmentResult` | `Path: requestId`; `Body: AssignmentCommand` | Gán kỹ thuật lần đầu hoặc thay kỹ thuật cho dự án. Mỗi lần thay đổi tạo bản ghi phân công mới và lưu bản ghi cũ trong lịch sử. Truy vết: UC-C03, Q06, SD-04.07–SD-04.08, CL-12. |

### 3.5. Duyệt đổi/hủy lịch khảo sát

| STT | Tên API | Endpoint | Response | Request | Mục đích của API |
|---:|---|---|---|---|---|
| 14 | Hàng đợi yêu cầu đổi/hủy lịch | `GET /api/v1/admin/visit-schedule-change-requests` | `200 · ML-COM-000 · Page<ScheduleChangeRequestSummary>` | `Query: status?, projectId?, technicianId?, from?, to?, page?, pageSize?` | Xem yêu cầu chờ duyệt; mặc định lọc `PENDING`. Truy vết: Q07, SD-07, AC-07. |
| 15 | Chi tiết yêu cầu đổi/hủy lịch | `GET /api/v1/admin/visit-schedule-change-requests/{requestId}` | `200 · ML-COM-000 · ScheduleChangeRequest` | `Path: requestId` | Xem lịch gốc, hành động đề nghị, lý do và người gửi. Truy vết: Q07, CL-16, CL-28. |
| 16 | Duyệt hoặc từ chối đổi/hủy lịch | `POST /api/v1/admin/visit-schedule-change-requests/{requestId}/decision` | `200 · ML-SCHEDULE-002/003/004 · ScheduleDecisionResult` | `Path: requestId`; `Body: ScheduleDecisionRequest` | Khi duyệt đổi lịch, tạo lịch mới và thay thế lịch cũ; khi duyệt hủy, hủy lịch gốc. Từ chối giữ lịch gốc và chuỗi nhắc hiện tại. Truy vết: Q07, SD-07, SD-08, CL-16, CL-28. |

### 3.6. Duyệt ngoại lệ vị trí SiteVisit

| STT | Tên API | Endpoint | Response | Request | Mục đích của API |
|---:|---|---|---|---|---|
| 17 | Hàng đợi xác minh vị trí cần Admin xử lý | `GET /api/v1/admin/site-visit-location-reviews` | `200 · ML-COM-000 · Page<LocationReviewSummary>` | `Query: status?, projectId?, technicianId?, from?, to?, page?, pageSize?` | Liệt kê SiteVisit lệch quá 50 m, GPS thiếu hoặc accuracy GPS lớn hơn 50 m; GPS đủ chính xác và trong ngưỡng không vào hàng đợi. Truy vết: Q08, UC-D03, SD-08.03–SD-08.04. |
| 18 | Chi tiết ngoại lệ vị trí | `GET /api/v1/admin/site-visit-location-reviews/{siteVisitId}` | `200 · ML-COM-000 · LocationReview` | `Path: siteVisitId` | Xem SiteVisit, lịch, công trình, tọa độ ghi nhận, độ lệch và xác nhận của Kỹ thuật trước khi quyết định. Truy vết: Q08, CL-17, CL-18. |
| 19 | Duyệt, từ chối hoặc ghi đè xác minh vị trí | `POST /api/v1/admin/site-visit-location-reviews/{siteVisitId}/decision` | `200 · ML-VISIT-002/003/004 · LocationDecisionResult` | `Path: siteVisitId`; `Body: LocationDecisionRequest` | Duyệt ngoại lệ, từ chối công nhận buổi hoặc ghi đè kết quả GPS. Thiếu GPS chỉ được duyệt sau khi Kỹ thuật đã xác nhận; ghi đè yêu cầu quyền Admin toàn cục và lý do. Truy vết: Q08, AC-07.05, SD-08.03–SD-08.04. |

### 3.7. Đánh giá buổi làm việc của Kỹ thuật

| STT | Tên API | Endpoint | Response | Request | Mục đích của API |
|---:|---|---|---|---|---|
| 20 | Danh sách đánh giá SiteVisit | `GET /api/v1/admin/visit-feedback` | `200 · ML-COM-000 · Page<VisitFeedback>` | `Query: projectId?, siteVisitId?, technicianId?, rating?, from?, to?, page?, pageSize?` | Xem đánh giá khách hàng theo thang 1–5 sao để giám sát chất lượng. Admin chỉ xem, không sửa hoặc xóa đánh giá. Truy vết: UC-D07, Q09, SD-08.11–SD-08.12, CL-20. |

### 3.8. Thông báo Admin

| STT | Tên API | Endpoint | Response | Request | Mục đích của API |
|---:|---|---|---|---|---|
| 21 | Danh sách thông báo Admin | `GET /api/v1/admin/notifications` | `200 · ML-COM-000 · Page<AdminNotification>` | `Query: kind?, isRead?, from?, to?, page?, pageSize?` | Đọc thông báo được gửi tới Admin, gồm thông báo AI và yêu cầu chỉ thị. Việc đọc thông báo không chặn các luồng nghiệp vụ. Truy vết: UC-G01, SD-11.03–SD-11.07, CL-29. |
| 22 | Đánh dấu thông báo đã đọc | `POST /api/v1/admin/notifications/{notificationId}/read` | `200 · ML-NOTIFY-002 · AdminNotification` | `Path: notificationId`; — | Lưu thời điểm Admin đọc thông báo để cập nhật hộp thư và số chưa đọc. Truy vết: CL-29; hành vi đánh dấu đọc là quy ước giao diện Admin. |

### 3.9. Trợ lý AI

| STT | Tên API | Endpoint | Response | Request | Mục đích của API |
|---:|---|---|---|---|---|
| 23 | Danh sách tình hình AI phát hiện | `GET /api/v1/admin/ai/findings` | `200 · ML-COM-000 · Page<AIReviewFinding>` | `Query: requiresInstruction?, from?, to?, page?, pageSize?` | Xem các tình hình AI đã ghi nhận và lọc những tình hình cần chỉ thị Admin. Truy vết: UC-G01, SD-11.01–SD-11.05, CL-32–CL-33. |
| 24 | Chi tiết tình hình AI | `GET /api/v1/admin/ai/findings/{findingId}` | `200 · ML-COM-000 · AIReviewFinding` | `Path: findingId` | Xem tóm tắt phát hiện và ngữ cảnh nghiệp vụ liên quan. Truy vết: UC-G01, CL-33. |
| 25 | Danh sách yêu cầu chỉ thị AI | `GET /api/v1/admin/ai/instruction-requests` | `200 · ML-COM-000 · Page<AIInstructionRequest>` | `Query: status?, findingId?, from?, to?, page?, pageSize?` | Xem yêu cầu AI đang chờ hoặc đã được trả lời; mặc định lọc `WAITING`. Truy vết: UC-G01, SD-11.05–SD-11.08, CL-34. |
| 26 | Chi tiết yêu cầu chỉ thị AI | `GET /api/v1/admin/ai/instruction-requests/{requestId}` | `200 · ML-COM-000 · AIInstructionRequest` | `Path: requestId` | Đọc câu hỏi, tình hình AI gắn kèm và chỉ thị đã ghi nếu có. Truy vết: UC-G01, UC-G02, CL-33–CL-35. |
| 27 | Gửi chỉ thị cho AI | `POST /api/v1/admin/ai/instruction-requests/{requestId}/instructions` | `201 · ML-AI-003 · AdminInstruction` | `Path: requestId`; `Body: AdminInstructionCommand` | Ghi một chỉ thị cho yêu cầu đang chờ và chuyển yêu cầu sang `ANSWERED`. Chỉ thị được chuyển về AI để tiếp nhận; API không ra lệnh AI tự thi hành. Truy vết: UC-G02, SD-11.09–SD-11.10, CL-32, CL-35. |

### 3.10. Tạo account nhân viên

| STT | Tên API | Endpoint | Response | Request | Mục đích của API |
|---:|---|---|---|---|---|
| 28 | Tạo account nhân viên | `POST /api/v1/admin/employees` | `201 · ML-COM-001 · EmployeeCreated` | Header: `Idempotency-Key`; Body: `CreateEmployeeRequest` | Tạo account đang hoạt động cho SALE hoặc TECHNICIAN. Người gọi phải là Admin; API không tạo ADMIN hoặc CUSTOMER. Mật khẩu ban đầu được băm Argon2id và không trả lại. |
| 29 | Nhập hàng loạt Lead chưa phân công | `POST /api/v1/admin/leads/bulk` | `200 · ML-COM-001 · BulkLeadImportResult` | Header: `Idempotency-Key`; Body: `BulkLeadImportRequest` | Kiểm tra độc lập tối đa 500 dòng, tạo các Lead hợp lệ chưa phân công, bỏ qua số điện thoại trùng và trả trạng thái cùng lỗi cho từng dòng. |
| 30 | Phân công hàng loạt Lead cho Sale | `POST /api/v1/admin/leads/assignments` | `200 · ML-COM-001 · LeadAssignmentResult` | Header: `Idempotency-Key`; Body: `AssignLeadsRequest` | Khóa và phân công nguyên tử 1–500 Lead đang chưa phân công cho một Sale hoạt động trong phạm vi Admin. Nếu một Lead không còn hợp lệ, toàn bộ batch bị từ chối. |

### 3.11. Kết quả theo nhánh command

Các code trong bảng danh mục API là các kết quả thành công có thể trả về tùy nội dung command; quyết định nghiệp vụ bị từ chối vẫn là response thành công nếu trạng thái đã được ghi.

| STT | Điều kiện | HTTP / business code | Kết quả trong `data` |
|---:|---|---|---|
| 7 | `decision=APPROVE` | `200 · ML-CONTRACT-001` | `request.status=APPROVED`; `signingAllowed=true`. |
| 7 | `decision=REJECT` | `200 · ML-CONTRACT-002` | `request.status=REJECTED`; `signingAllowed=false`; `reason` được lưu. |
| 7 | `decision=REQUEST_CHANGES` | `200 · ML-CONTRACT-003` | `request.status=NEEDS_INFO`; `signingAllowed=false`; `reason` được lưu để Sale bổ sung. |
| 13 | Phân công lần đầu | `201 · ML-ASSIGN-001` | `activeAssignment` mới; `previousAssignment=null`. |
| 13 | Thay Kỹ thuật hiện tại | `201 · ML-ASSIGN-002` | Assignment cũ thành `REPLACED`; assignment mới là `ACTIVE`; trả cả hai bản ghi. |
| 16 | Duyệt yêu cầu `RESCHEDULE` | `200 · ML-SCHEDULE-002` | Lịch gốc `SUPERSEDED`; tạo `replacementSchedule`; khởi tạo chuỗi nhắc mới nếu loại lịch có nhắc. |
| 16 | Duyệt yêu cầu `CANCEL` | `200 · ML-SCHEDULE-003` | Lịch gốc `CANCELLED`; `replacementSchedule=null`; chuỗi nhắc cũ dừng. |
| 16 | `decision=REJECT` | `200 · ML-SCHEDULE-004` | Yêu cầu `REJECTED`; lịch gốc và chuỗi nhắc đang có tiếp tục hiệu lực. |
| 19 | `decision=APPROVE` | `200 · ML-VISIT-002` | `reviewStatus=APPROVED`; `visitRecognized=true`. |
| 19 | `decision=OVERRIDE` | `200 · ML-VISIT-003` | `reviewStatus=OVERRIDDEN`; kết quả mới cùng lý do được ghi audit. |
| 19 | `decision=REJECT` | `200 · ML-VISIT-004` | `reviewStatus=REJECTED`; `visitRecognized=false`. |
| 22 | Thông báo được đánh dấu đã đọc | `200 · ML-NOTIFY-002` | Trả `AdminNotification` với `readAt` đã được đặt; gửi lại cùng idempotency key trả lại kết quả command đã lưu. |
| 27 | Chỉ thị được lưu và bàn giao cho AI tiếp nhận | `201 · ML-AI-003` | Trả `AdminInstruction`; yêu cầu chuyển sang `ANSWERED`, không khẳng định AI đã thực thi. |

## 4. Cấu trúc Request và Response

Các schema dưới đây mô tả kiểu dữ liệu. Bảng field chi tiết, tính bắt buộc, ý nghĩa và ví dụ nằm trong mục 4.8; ví dụ hoàn chỉnh riêng cho từng API nằm trong mục 8. Mọi response dùng envelope tại [`responses.md`](../core/responses.md).

### 4.1. Phiên và tổng quan

```text
AdminSession {
  "adminId": "Identifier",
  "displayName": "String",
  "role": "Admin",
  "adminScope": "GLOBAL | SALES_MANAGER",
  "managedSaleIds": ["Identifier"],
  "permissions": ["String"]
}

AdminOverview {
  "pendingContractRequests": "Integer",
  "pendingProjectRequests": "Integer",
  "pendingScheduleChangeRequests": "Integer",
  "pendingLocationReviews": "Integer",
  "waitingAIInstructionRequests": "Integer",
  "unreadNotifications": "Integer",
  "asOf": "DateTime"
}
```

### 4.2. Giám sát Sale

```text
SaleSummary {
  "saleId": "Identifier",
  "displayName": "String",
  "leadCount": "Integer",
  "careEvaluationCount": "Integer",
  "averageCareScore": "Number | null",
  "potentialCounts": {
    "HOT": "Integer",
    "WARM": "Integer",
    "COOL": "Integer",
    "COLD": "Integer",
    "UNKNOWN": "Integer",
    "NOT_INTERESTED": "Integer"
  },
  "lastActivityAt": "DateTime | null"
}

CareEvaluation {
  "evaluationId": "Identifier",
  "saleId": "Identifier",
  "leadId": "Identifier",
  "score": "Number",
  "maxScore": "Number",
  "passed": "Boolean",
  "evaluatedAt": "DateTime",
  "criteria": [
    {
      "criterionId": "String",
      "score": "Number",
      "evidenceRefs": ["EvidenceRef"]
    }
  ]
}

EvidenceRef {
  "contentRef": "String",
  "excerpt": "String | null",
  "occurredAt": "DateTime | null"
}
```

`criteria` theo bộ tiêu chí chăm sóc đã được quy định cho nghiệp vụ Q03; API trả kết quả và tham chiếu bằng chứng hiện có, không tạo hoặc sửa đánh giá.

### 4.3. Yêu cầu tạo hợp đồng

```text
ContractRequestSummary {
  "requestId": "Identifier",
  "leadId": "Identifier",
  "sale": {"saleId": "Identifier", "displayName": "String"},
  "customerName": "String",
  "nationalIdMasked": "String",
  "serviceName": "String",
  "status": "PENDING | APPROVED | REJECTED | NEEDS_INFO",
  "submittedAt": "DateTime"
}

ContractRequest extends ContractRequestSummary {
  "customer": {
    "fullName": "String",
    "age": "Integer",
    "nationalId": "String",
    "address": "String",
    "serviceName": "String"
  },
  "decision": {
    "decision": "APPROVE | REJECT | REQUEST_CHANGES | null",
    "reason": "String | null",
    "decidedBy": "Identifier | null",
    "decidedAt": "DateTime | null"
  }
}

ContractDecisionRequest {
  "decision": "APPROVE | REJECT | REQUEST_CHANGES",
  "reason": "String | null"
}

ContractRequestDecisionResult {
  "request": "ContractRequest",
  "signingAllowed": "Boolean"
}
```

`reason` bắt buộc với `REJECT` và `REQUEST_CHANGES`; khi `APPROVE`, lý do có thể bỏ trống. Danh sách chỉ trả CCCD đã che; endpoint chi tiết trả CCCD đầy đủ cho Admin có quyền.

### 4.4. Dự án, yêu cầu bàn giao và phân công

```text
OwnerDetails {
  "fullName": "String",
  "phone": "String",
  "address": "String",
  "age": "Integer | null",
  "nationalId": "String | null",
  "serviceName": "String | null",
  "notes": "String | null"
}

ProjectRequestSummary {
  "requestId": "Identifier",
  "projectId": "Identifier",
  "sale": {"saleId": "Identifier", "displayName": "String"},
  "ownerName": "String",
  "address": "String",
  "status": "SUBMITTED | ASSIGNED",
  "submittedAt": "DateTime"
}

ProjectRequest extends ProjectRequestSummary {
  "ownerDetails": "OwnerDetails",
  "assignment": "TechnicalAssignment | null"
}

ProjectSummary {
  "projectId": "Identifier",
  "createdAt": "DateTime",
  "stage": "HANDOVER | INITIAL_SURVEY | CONSTRUCTION_TO_OH | INSTALLATION | COMPLETED",
  "sale": {"saleId": "Identifier", "displayName": "String"},
  "activeAssignment": "TechnicalAssignment | null",
  "nextVisitSchedule": "VisitSchedule | null"
}

AdminProjectDetail extends ProjectSummary {
  "ownerDetails": "OwnerDetails | null",
  "sites": [
    {"siteId": "Identifier", "address": "String", "latitude": "Number | null", "longitude": "Number | null"}
  ],
  "projectRequests": ["ProjectRequestSummary"],
  "assignmentHistory": ["TechnicalAssignment"]
}

TechnicianOption {
  "technicianId": "Identifier",
  "displayName": "String"
}

AssignmentCommand {
  "technicianId": "Identifier",
  "reason": "String | null"
}

TechnicalAssignment {
  "assignmentId": "Identifier",
  "requestId": "Identifier",
  "projectId": "Identifier",
  "technician": {"technicianId": "Identifier", "displayName": "String"},
  "assignedBy": "Identifier",
  "assignedAt": "DateTime",
  "status": "ACTIVE | REPLACED",
  "reason": "String | null"
}

AssignmentResult {
  "activeAssignment": "TechnicalAssignment",
  "previousAssignment": "TechnicalAssignment | null"
}
```

Trường bắt buộc của `OwnerDetails` là `fullName`, `phone`, `address`; các trường còn lại có thể rỗng nếu Sale chưa có dữ liệu. `reason` bắt buộc khi thay đổi kỹ thuật đang có, không bắt buộc ở lần phân công đầu.

### 4.5. Đổi/hủy lịch

```text
ScheduleChangeRequestSummary {
  "requestId": "Identifier",
  "scheduleId": "Identifier",
  "projectId": "Identifier",
  "requestedAction": "RESCHEDULE | CANCEL",
  "status": "PENDING | APPROVED | REJECTED",
  "requestedAt": "DateTime",
  "requester": {"userId": "Identifier", "displayName": "String", "role": "String"}
}

ScheduleChangeRequest extends ScheduleChangeRequestSummary {
  "reason": "String",
  "requestedDateTime": "DateTime | null",
  "originalSchedule": "VisitSchedule"
}

ScheduleDecisionRequest {
  "decision": "APPROVE | REJECT",
  "reason": "String | null",
  "replacementSchedule": {
    "scheduledAt": "DateTime",
    "purpose": "INITIAL_SURVEY | PIT | CONSTRUCTION_CHECK"
  } | null
}

VisitSchedule {
  "scheduleId": "Identifier",
  "siteId": "Identifier",
  "projectId": "Identifier",
  "technicianId": "Identifier",
  "scheduledAt": "DateTime",
  "purpose": "INITIAL_SURVEY | PIT | CONSTRUCTION_CHECK",
  "status": "SCHEDULED | CANCELLED | SUPERSEDED",
  "replacesScheduleId": "Identifier | null"
}

ScheduleDecisionResult {
  "request": "ScheduleChangeRequestSummary",
  "originalSchedule": "VisitSchedule",
  "replacementSchedule": "VisitSchedule | null",
  "reminderSeries": {"status": "ACTIVE | SUPERSEDED", "dayCount": 3} | null
}
```

`replacementSchedule` bắt buộc khi `decision=APPROVE` và `requestedAction=RESCHEDULE`; các trường hợp còn lại phải để `null` hoặc bỏ trường này. Chấp thuận đổi lịch tạo một `VisitSchedule` mới, đánh dấu lịch cũ `SUPERSEDED` và dừng chuỗi nhắc cũ trước khi khởi tạo chuỗi mới. Chấp thuận hủy đánh dấu lịch cũ `CANCELLED` và dừng chuỗi nhắc. Từ chối giữ nguyên lịch và chuỗi nhắc hiện hành.

Chuỗi nhắc lịch kiểm tra gửi một thông báo mỗi ngày vào D−3, D−2 và D−1 theo `Asia/Ho_Chi_Minh`; không gửi thêm thông báo nhắc trong ngày D. Lịch khảo sát ban đầu không tự tạo chuỗi nhắc kiểm tra.

### 4.6. Ngoại lệ GPS và phản hồi khách hàng

```text
LocationReviewSummary {
  "siteVisitId": "Identifier",
  "projectId": "Identifier",
  "siteId": "Identifier",
  "technician": {"technicianId": "Identifier", "displayName": "String"},
  "gpsStatus": "WITHIN_RANGE | OUT_OF_RANGE | MISSING",
  "distanceMeters": "Number | null",
  "reviewStatus": "PENDING | APPROVED | REJECTED | OVERRIDDEN",
  "visitedAt": "DateTime"
}

LocationReview extends LocationReviewSummary {
  "schedule": "VisitSchedule",
  "site": {"siteId": "Identifier", "address": "String", "latitude": "Number | null", "longitude": "Number | null"},
  "locationChecks": [
    {"latitude": "Number", "longitude": "Number", "checkedAt": "DateTime", "distanceMeters": "Number | null"}
  ],
  "technicianConfirmedAt": "DateTime | null"
}

LocationDecisionRequest {
  "decision": "APPROVE | REJECT | OVERRIDE",
  "reason": "String | null"
}

LocationDecisionResult {
  "siteVisitId": "Identifier",
  "reviewStatus": "APPROVED | REJECTED | OVERRIDDEN",
  "visitRecognized": "Boolean",
  "decidedBy": "Identifier",
  "decidedAt": "DateTime",
  "reason": "String | null"
}

VisitFeedback {
  "feedbackId": "Identifier",
  "siteVisitId": "Identifier",
  "projectId": "Identifier",
  "technician": {"technicianId": "Identifier", "displayName": "String"},
  "customer": {"customerId": "Identifier", "displayName": "String"},
  "rating": "Integer",
  "comment": "String | null",
  "submittedAt": "DateTime"
}
```

Khoảng cách đến công trình `<= 50 m` với accuracy GPS `<= 50 m` được công nhận tự động. Khoảng cách hoặc accuracy lớn hơn `50 m` cần quyết định Admin. Với GPS thiếu hoặc accuracy lớn hơn `50 m`, Kỹ thuật phải xác nhận và nêu lý do trước khi Admin duyệt. `OVERRIDE` ghi nhận ngoại lệ do Admin toàn cục quyết định và bắt buộc có `reason`; `REJECT` cũng bắt buộc có `reason`. SiteVisit chưa được duyệt hoặc bị từ chối không được tính là buổi kiểm tra hợp lệ.

### 4.7. Thông báo và trợ lý AI

```text
AdminNotification {
  "notificationId": "Identifier",
  "kind": "CONTRACT_REQUEST | PROJECT_REQUEST | SCHEDULE_CHANGE_REQUEST | LOCATION_REVIEW | AI_FINDING | AI_INSTRUCTION_REQUEST",
  "message": "String",
  "createdAt": "DateTime",
  "sentAt": "DateTime | null",
  "readAt": "DateTime | null",
  "relatedEntityType": "String | null",
  "relatedEntityId": "Identifier | null"
}

AIReviewFinding {
  "findingId": "Identifier",
  "summary": "String",
  "detectedAt": "DateTime",
  "subjectType": "SALE | TECHNICIAN | CUSTOMER | PROJECT",
  "subjectId": "Identifier | null",
  "requiresInstruction": "Boolean"
}

AIInstructionRequest {
  "requestId": "Identifier",
  "finding": "AIReviewFinding",
  "question": "String",
  "requestedAt": "DateTime",
  "status": "WAITING | ANSWERED",
  "instruction": "AdminInstruction | null"
}

AdminInstructionCommand {
  "content": "String"
}

AdminInstruction {
  "instructionId": "Identifier",
  "requestId": "Identifier",
  "content": "String",
  "issuedBy": "Identifier",
  "issuedAt": "DateTime"
}
```

`content` phải là chuỗi không rỗng. Mỗi `AIInstructionRequest` đang `WAITING` nhận tối đa một `AdminInstruction`; gửi thêm sau khi đã trả lời nhận `409 ML-AI-102`. Hệ thống ghi chỉ thị và chuyển nó cho AIReviewService tiếp nhận; API không kích hoạt hành động tự động trên dự án, Sale, Kỹ thuật hoặc Khách hàng.

### 4.8. Bảng mô tả từng field

`Required=Có` nghĩa là field luôn có trong resource; field `null` vẫn có thể mang giá trị rỗng theo kiểu. `Không` nghĩa là field có thể bỏ; `Theo điều kiện` nghĩa là phải gửi khi điều kiện nghiệp vụ được nêu trong cột ý nghĩa xảy ra. Các response lồng nhau dùng lại schema được nêu trong cột `Schema.Field`; ví dụ object/mảng đầy đủ được dẫn chiếu tới API tương ứng trong mục 8.

| Schema.Field | Kiểu | Required | Ví dụ | Ý nghĩa |
|---|---|---:|---|---|
| `AdminSession.adminId` | string | Có | `usr_100` | Định danh Admin hiện tại. |
| `AdminSession.displayName` | string | Có | `Nguyễn An` | Tên hiển thị. |
| `AdminSession.role` | enum | Có | `Admin` | Vai trò tài khoản. |
| `AdminSession.adminScope` | enum | Có | `GLOBAL` | Cấp quyền: `GLOBAL` hoặc `SALES_MANAGER`. |
| `AdminSession.managedSaleIds` | string[] | Có | `["usr_201"]` | Sale được quản lý; `[]` với Admin toàn cục. |
| `AdminSession.permissions` | string[] | Có | `["sales:read"]` | Quyền hiệu lực để hiển thị giao diện; server vẫn tự kiểm tra quyền. |
| `AdminOverview.pendingContractRequests` | integer | Có | `3` | Yêu cầu tạo hợp đồng đang chờ. |
| `AdminOverview.pendingProjectRequests` | integer | Có | `5` | Yêu cầu bàn giao đang chờ phân công. |
| `AdminOverview.pendingScheduleChangeRequests` | integer | Có | `2` | Yêu cầu đổi/hủy lịch đang chờ. |
| `AdminOverview.pendingLocationReviews` | integer | Có | `1` | Ngoại lệ GPS cần Admin xử lý. |
| `AdminOverview.waitingAIInstructionRequests` | integer | Có | `4` | Yêu cầu chỉ thị AI đang chờ. |
| `AdminOverview.unreadNotifications` | integer | Có | `6` | Thông báo chưa đọc. |
| `AdminOverview.asOf` | DateTime | Có | `2026-12-05T09:30:00+07:00` | Thời điểm tổng hợp số liệu. |
| `SaleSummary.saleId` | string | Có | `usr_201` | Định danh Sale. |
| `SaleSummary.displayName` | string | Có | `Trần Bình` | Tên hiển thị Sale. |
| `SaleSummary.leadCount` | integer | Có | `18` | Số hồ sơ khách thuộc Sale trong phạm vi bộ lọc. |
| `SaleSummary.careEvaluationCount` | integer | Có | `12` | Số đánh giá chăm sóc. |
| `SaleSummary.averageCareScore` | number \| null | Có | `84.5` | Điểm chăm sóc trung bình; `null` khi chưa có đánh giá. |
| `SaleSummary.potentialCounts` | object | Có | `{"HOT":2,"WARM":5,"COOL":4,"COLD":3,"UNKNOWN":2,"NOT_INTERESTED":2}` | Bản đồ số lượng theo từng mức tiềm năng; các key được liệt kê riêng bên dưới. |
| `SaleSummary.potentialCounts.HOT` | integer | Có | `2` | Số lead được phân loại HOT. |
| `SaleSummary.potentialCounts.WARM` | integer | Có | `5` | Số lead được phân loại WARM. |
| `SaleSummary.potentialCounts.COOL` | integer | Có | `4` | Số lead được phân loại COOL. |
| `SaleSummary.potentialCounts.COLD` | integer | Có | `3` | Số lead được phân loại COLD. |
| `SaleSummary.potentialCounts.UNKNOWN` | integer | Có | `2` | Số lead chưa có phân loại tiềm năng. |
| `SaleSummary.potentialCounts.NOT_INTERESTED` | integer | Có | `2` | Số lead được xác định không quan tâm. |
| `SaleSummary.lastActivityAt` | DateTime \| null | Có | `2026-12-04T15:10:00+07:00` | Hoạt động gần nhất; `null` nếu chưa có. |
| `CareEvaluation.evaluationId` | string | Có | `ce_301` | Định danh đánh giá. |
| `CareEvaluation.saleId` | string | Có | `usr_201` | Sale được đánh giá. |
| `CareEvaluation.leadId` | string | Có | `ld_901` | Hồ sơ khách liên quan. |
| `CareEvaluation.score` | number | Có | `86` | Điểm đạt được. |
| `CareEvaluation.maxScore` | number | Có | `100` | Điểm tối đa theo tiêu chí áp dụng. |
| `CareEvaluation.passed` | boolean | Có | `true` | Kết quả đạt theo ngưỡng Q03. |
| `CareEvaluation.evaluatedAt` | DateTime | Có | `2026-12-04T15:10:00+07:00` | Thời điểm đánh giá. |
| `CareEvaluation.criteria[]` | object[] | Có | `[{"criterionId":"C01","score":8,"evidenceRefs":[]}]` | Kết quả theo từng tiêu chí. |
| `CareEvaluation.criteria[].criterionId` | string | Có | `C01` | Mã tiêu chí Q03. |
| `CareEvaluation.criteria[].score` | number | Có | `8` | Điểm của tiêu chí. |
| `CareEvaluation.criteria[].evidenceRefs` | EvidenceRef[] | Có | `[{"contentRef":"ev_01","excerpt":"Khách xác nhận cần khảo sát","occurredAt":null}]` | Bằng chứng gắn với tiêu chí. |
| `EvidenceRef.contentRef` | string | Có | `ev_01` | Reference opaque tới nội dung đã lưu. |
| `EvidenceRef.excerpt` | string \| null | Có | `Khách xác nhận cần khảo sát` | Trích đoạn an toàn để hiển thị; không thay reference nguồn. |
| `EvidenceRef.occurredAt` | DateTime \| null | Có | `2026-12-04T15:00:00+07:00` | Thời điểm bằng chứng phát sinh. |
| `ContractRequestSummary.requestId` | string | Có | `cr_104` | Định danh yêu cầu tạo hợp đồng. |
| `ContractRequestSummary.leadId` | string | Có | `ld_901` | Hồ sơ khách nguồn. |
| `ContractRequestSummary.sale` | object | Có | `{"saleId":"usr_201","displayName":"Trần Bình"}` | Sale gửi yêu cầu. |
| `ContractRequestSummary.sale.saleId` | string | Có | `usr_201` | Định danh Sale gửi yêu cầu. |
| `ContractRequestSummary.sale.displayName` | string | Có | `Trần Bình` | Tên hiển thị Sale gửi yêu cầu. |
| `ContractRequestSummary.customerName` | string | Có | `Lê Minh` | Tên khách. |
| `ContractRequestSummary.nationalIdMasked` | string | Có | `********1234` | CCCD che trong danh sách. |
| `ContractRequestSummary.serviceName` | string | Có | `Thang máy gia đình` | Dịch vụ đề nghị. |
| `ContractRequestSummary.status` | enum | Có | `PENDING` | `PENDING`, `APPROVED`, `REJECTED` hoặc `NEEDS_INFO`. |
| `ContractRequestSummary.submittedAt` | DateTime | Có | `2026-12-04T10:00:00+07:00` | Thời điểm Sale gửi yêu cầu. |
| `ContractRequest.customer` | object | Có | `{"fullName":"Lê Minh","age":42,"nationalId":"012345678912","address":"12 Nguyễn Trãi, Hà Nội","serviceName":"Thang máy gia đình"}` | Hồ sơ khách chi tiết; chỉ trả ở endpoint chi tiết cho Admin có quyền. |
| `ContractRequest.customer.fullName` | string | Có | `Lê Minh` | Họ tên khách. |
| `ContractRequest.customer.age` | integer | Có | `42` | Tuổi khách. |
| `ContractRequest.customer.nationalId` | string | Có | `012345678912` | CCCD đầy đủ; chỉ endpoint chi tiết cho Admin có quyền. |
| `ContractRequest.customer.address` | string | Có | `12 Nguyễn Trãi, Hà Nội` | Địa chỉ khách. |
| `ContractRequest.customer.serviceName` | string | Có | `Thang máy gia đình` | Tên dịch vụ. |
| `ContractRequest.decision` | object | Có | `{"decision":null,"reason":null,"decidedBy":null,"decidedAt":null}` | Quyết định gần nhất; các thuộc tính con có thể null trước khi xử lý. |
| `ContractRequest.decision.decision` | enum \| null | Có | `APPROVE` | Quyết định gần nhất; `null` khi chưa xử lý. |
| `ContractRequest.decision.reason` | string \| null | Có | `Đủ thông tin` | Lý do Admin ghi nhận. |
| `ContractRequest.decision.decidedBy` | string \| null | Có | `usr_100` | Admin ra quyết định. |
| `ContractRequest.decision.decidedAt` | DateTime \| null | Có | `2026-12-04T11:00:00+07:00` | Thời điểm ra quyết định. |
| `ContractDecisionRequest.decision` | enum | Có | `APPROVE` | `APPROVE`, `REJECT` hoặc `REQUEST_CHANGES`. |
| `ContractDecisionRequest.reason` | string \| null | Theo điều kiện | `Thiếu địa chỉ chi tiết` | Bắt buộc với `REJECT` và `REQUEST_CHANGES`; với `APPROVE` có thể bỏ hoặc gửi `null`. |
| `ContractRequestDecisionResult.request` | ContractRequest | Có | Ví dụ đầy đủ tại API 07 | Yêu cầu sau khi cập nhật trạng thái. |
| `ContractRequestDecisionResult.signingAllowed` | boolean | Có | `true` | `true` chỉ khi yêu cầu đã `APPROVED`. |
| `OwnerDetails.fullName` | string | Có | `Lê Minh` | Họ tên chủ nhà. |
| `OwnerDetails.phone` | string | Có | `0901234567` | Số điện thoại liên hệ. |
| `OwnerDetails.address` | string | Có | `12 Nguyễn Trãi, Hà Nội` | Địa chỉ công trình/chủ nhà. |
| `OwnerDetails.age` | integer \| null | Không | `42` | Tuổi nếu đã có. |
| `OwnerDetails.nationalId` | string \| null | Không | `012345678912` | CCCD nếu đã có. |
| `OwnerDetails.serviceName` | string \| null | Không | `Thang máy gia đình` | Dịch vụ gắn dự án nếu đã biết. |
| `OwnerDetails.notes` | string \| null | Không | `Nhà đang hoàn thiện` | Thông tin bổ sung phục vụ bàn giao. |
| `ProjectRequestSummary.requestId` | string | Có | `pr_401` | Định danh yêu cầu bàn giao. |
| `ProjectRequestSummary.projectId` | string | Có | `pj_701` | Dự án liên quan. |
| `ProjectRequestSummary.sale` | object | Có | `{"saleId":"usr_201","displayName":"Trần Bình"}` | Sale gửi hồ sơ. |
| `ProjectRequestSummary.sale.saleId` | string | Có | `usr_201` | Định danh Sale gửi hồ sơ. |
| `ProjectRequestSummary.sale.displayName` | string | Có | `Trần Bình` | Tên hiển thị Sale gửi hồ sơ. |
| `ProjectRequestSummary.ownerName` | string | Có | `Lê Minh` | Tên chủ nhà. |
| `ProjectRequestSummary.address` | string | Có | `12 Nguyễn Trãi, Hà Nội` | Địa chỉ để Admin đánh giá phân công. |
| `ProjectRequestSummary.status` | enum | Có | `SUBMITTED` | `SUBMITTED` hoặc `ASSIGNED`; không có trạng thái duyệt. |
| `ProjectRequestSummary.submittedAt` | DateTime | Có | `2026-12-04T12:00:00+07:00` | Thời điểm Sale gửi. |
| `ProjectRequest.ownerDetails` | OwnerDetails | Có | Ví dụ đầy đủ tại API 11 | Hồ sơ chủ nhà chi tiết. |
| `ProjectRequest.assignment` | TechnicalAssignment \| null | Có | `null` | Phân công hiện hành nếu đã có. |
| `ProjectSummary.projectId` | string | Có | `pj_701` | Định danh dự án. |
| `ProjectSummary.createdAt` | DateTime | Có | `2026-12-01T08:00:00+07:00` | Thời điểm tạo dự án. |
| `ProjectSummary.stage` | enum | Có | `INITIAL_SURVEY` | Giai đoạn suy ra từ tiến độ: `HANDOVER`, `INITIAL_SURVEY`, `CONSTRUCTION_TO_OH`, `INSTALLATION`, `COMPLETED`. |
| `ProjectSummary.sale` | object | Có | `{"saleId":"usr_201","displayName":"Trần Bình"}` | Sale phụ trách. |
| `ProjectSummary.sale.saleId` | string | Có | `usr_201` | Định danh Sale phụ trách. |
| `ProjectSummary.sale.displayName` | string | Có | `Trần Bình` | Tên hiển thị Sale phụ trách. |
| `ProjectSummary.activeAssignment` | TechnicalAssignment \| null | Có | Ví dụ đầy đủ tại API 13; `null` nếu chưa phân công | Phân công kỹ thuật đang hiệu lực. |
| `ProjectSummary.nextVisitSchedule` | VisitSchedule \| null | Có | Ví dụ lịch tại API 15; `null` nếu chưa có lịch | Lịch gần nhất còn hiệu lực. |
| `AdminProjectDetail.ownerDetails` | OwnerDetails \| null | Có | Ví dụ đầy đủ tại API 09; `null` nếu chưa có hồ sơ bàn giao | Chủ nhà nếu đã có hồ sơ bàn giao. |
| `AdminProjectDetail.sites[]` | object[] | Có | `[{"siteId":"st_1","address":"12 Nguyễn Trãi, Hà Nội","latitude":21.028,"longitude":105.834}]` | Các công trình của dự án. |
| `AdminProjectDetail.sites[].siteId` | string | Có | `st_1` | Định danh công trình. |
| `AdminProjectDetail.sites[].address` | string | Có | `12 Nguyễn Trãi, Hà Nội` | Địa chỉ công trình. |
| `AdminProjectDetail.sites[].latitude` | number \| null | Có | `21.028` | Vĩ độ công trình; `null` nếu chưa có. |
| `AdminProjectDetail.sites[].longitude` | number \| null | Có | `105.834` | Kinh độ công trình; `null` nếu chưa có. |
| `AdminProjectDetail.projectRequests[]` | ProjectRequestSummary[] | Có | Ví dụ đầy đủ tại API 10 | Các yêu cầu bàn giao gắn dự án. |
| `AdminProjectDetail.assignmentHistory[]` | TechnicalAssignment[] | Có | Ví dụ đầy đủ tại API 13 | Lịch sử phân công, gồm bản ghi đã thay. |
| `TechnicianOption.technicianId` | string | Có | `usr_303` | Định danh tài khoản Kỹ thuật. |
| `TechnicianOption.displayName` | string | Có | `Phạm Nam` | Tên hiển thị Kỹ thuật. |
| `AssignmentCommand.technicianId` | string | Có | `usr_303` | Kỹ thuật được chọn. |
| `AssignmentCommand.reason` | string \| null | Theo điều kiện | `Điều chỉnh khu vực phụ trách` | Bắt buộc khi thay người đang phụ trách; lần đầu có thể bỏ hoặc gửi `null`. |
| `TechnicalAssignment.assignmentId` | string | Có | `as_203` | Định danh lần phân công. |
| `TechnicalAssignment.requestId` | string | Có | `pr_401` | Yêu cầu bàn giao nguồn. |
| `TechnicalAssignment.projectId` | string | Có | `pj_701` | Dự án được phân công. |
| `TechnicalAssignment.technician` | object | Có | `{"technicianId":"usr_303","displayName":"Phạm Nam"}` | Tài khoản Kỹ thuật. |
| `TechnicalAssignment.technician.technicianId` | string | Có | `usr_303` | Định danh kỹ thuật được phân công. |
| `TechnicalAssignment.technician.displayName` | string | Có | `Phạm Nam` | Tên hiển thị kỹ thuật được phân công. |
| `TechnicalAssignment.assignedBy` | string | Có | `usr_100` | Admin phân công. |
| `TechnicalAssignment.assignedAt` | DateTime | Có | `2026-12-04T13:00:00+07:00` | Thời điểm phân công. |
| `TechnicalAssignment.status` | enum | Có | `ACTIVE` | `ACTIVE` hoặc `REPLACED`. |
| `TechnicalAssignment.reason` | string \| null | Có | `Điều chỉnh khu vực phụ trách` | Lý do thay đổi nếu có. |
| `AssignmentResult.activeAssignment` | TechnicalAssignment | Có | Ví dụ đầy đủ tại API 13 | Phân công hiện hành. |
| `AssignmentResult.previousAssignment` | TechnicalAssignment \| null | Có | `null` | Bản ghi bị thay; `null` ở lần đầu. |
| `ScheduleChangeRequestSummary.requestId` | string | Có | `scr_101` | Định danh yêu cầu đổi/hủy. |
| `ScheduleChangeRequestSummary.scheduleId` | string | Có | `vs_501` | Lịch gốc. |
| `ScheduleChangeRequestSummary.projectId` | string | Có | `pj_701` | Dự án liên quan. |
| `ScheduleChangeRequestSummary.requestedAction` | enum | Có | `RESCHEDULE` | `RESCHEDULE` hoặc `CANCEL`. |
| `ScheduleChangeRequestSummary.status` | enum | Có | `PENDING` | `PENDING`, `APPROVED` hoặc `REJECTED`. |
| `ScheduleChangeRequestSummary.requestedAt` | DateTime | Có | `2026-12-04T14:00:00+07:00` | Thời điểm tạo request. |
| `ScheduleChangeRequestSummary.requester` | object | Có | `{"userId":"usr_303","displayName":"Phạm Nam","role":"Technician"}` | Người yêu cầu. |
| `ScheduleChangeRequestSummary.requester.userId` | string | Có | `usr_303` | Định danh người gửi yêu cầu. |
| `ScheduleChangeRequestSummary.requester.displayName` | string | Có | `Phạm Nam` | Tên hiển thị người gửi yêu cầu. |
| `ScheduleChangeRequestSummary.requester.role` | string | Có | `Technician` | Vai trò của người gửi yêu cầu. |
| `ScheduleChangeRequest.reason` | string | Có | `Công trình chưa sẵn sàng` | Lý do người gửi. |
| `ScheduleChangeRequest.requestedDateTime` | DateTime \| null | Có | `2026-12-10T09:00:00+07:00` | Thời điểm đề nghị nếu là đổi lịch. |
| `ScheduleChangeRequest.originalSchedule` | VisitSchedule | Có | Ví dụ đầy đủ tại API 15 | Chi tiết lịch hiện tại. |
| `ScheduleDecisionRequest.decision` | enum | Có | `APPROVE` | `APPROVE` hoặc `REJECT`. |
| `ScheduleDecisionRequest.reason` | string \| null | Theo điều kiện | `Không thể đổi lịch vào ngày này` | Bắt buộc và không rỗng khi từ chối; khi duyệt có thể bỏ hoặc gửi `null`. |
| `ScheduleDecisionRequest.replacementSchedule` | object \| null | Theo điều kiện | `{"scheduledAt":"2026-12-10T09:00:00+07:00","purpose":"CONSTRUCTION_CHECK"}` | Bắt buộc khi duyệt `RESCHEDULE`; bỏ/null trong trường hợp khác. |
| `ScheduleDecisionRequest.replacementSchedule.scheduledAt` | DateTime | Theo điều kiện | `2026-12-10T09:00:00+07:00` | Thời điểm lịch thay thế; bắt buộc và phải ở tương lai khi duyệt đổi lịch. |
| `ScheduleDecisionRequest.replacementSchedule.purpose` | enum | Theo điều kiện | `CONSTRUCTION_CHECK` | Mục đích lịch thay thế: `INITIAL_SURVEY`, `PIT` hoặc `CONSTRUCTION_CHECK`. |
| `VisitSchedule.scheduleId` | string | Có | `vs_502` | Định danh lịch. |
| `VisitSchedule.siteId` | string | Có | `st_1` | Công trình. |
| `VisitSchedule.projectId` | string | Có | `pj_701` | Dự án. |
| `VisitSchedule.technicianId` | string | Có | `usr_303` | Kỹ thuật nhận lịch. |
| `VisitSchedule.scheduledAt` | DateTime | Có | `2026-12-10T09:00:00+07:00` | Ngày giờ có offset. |
| `VisitSchedule.purpose` | enum | Có | `CONSTRUCTION_CHECK` | `INITIAL_SURVEY`, `PIT`, `CONSTRUCTION_CHECK`. |
| `VisitSchedule.status` | enum | Có | `SCHEDULED` | `SCHEDULED`, `CANCELLED`, `SUPERSEDED`. |
| `VisitSchedule.replacesScheduleId` | string \| null | Có | `vs_501` | Lịch cũ bị thay; `null` nếu lịch đầu. |
| `ScheduleDecisionResult.request` | ScheduleChangeRequestSummary | Có | Ví dụ đầy đủ tại API 16 | Yêu cầu sau quyết định. |
| `ScheduleDecisionResult.originalSchedule` | VisitSchedule | Có | Ví dụ đầy đủ tại API 16 | Lịch trước quyết định. |
| `ScheduleDecisionResult.replacementSchedule` | VisitSchedule \| null | Có | Ví dụ đầy đủ tại API 16; `null` khi hủy/từ chối | Lịch mới khi reschedule. |
| `ScheduleDecisionResult.reminderSeries` | object \| null | Có | `{"status":"ACTIVE","dayCount":3}` | Chuỗi nhắc sau quyết định. |
| `ScheduleDecisionResult.reminderSeries.status` | enum | Theo điều kiện | `ACTIVE` | `ACTIVE` khi tạo chuỗi mới; `SUPERSEDED` khi chuỗi cũ bị dừng; `null` nếu không có chuỗi. |
| `ScheduleDecisionResult.reminderSeries.dayCount` | integer | Theo điều kiện | `3` | Số ngày nhắc của chuỗi lịch kiểm tra. |
| `LocationReviewSummary.siteVisitId` | string | Có | `sv_801` | Buổi khảo sát/kiểm tra. |
| `LocationReviewSummary.projectId` | string | Có | `pj_701` | Dự án chứa SiteVisit. |
| `LocationReviewSummary.siteId` | string | Có | `st_1` | Công trình của SiteVisit. |
| `LocationReviewSummary.technician` | object | Có | `{"technicianId":"usr_303","displayName":"Phạm Nam"}` | Kỹ thuật thực hiện. |
| `LocationReviewSummary.technician.technicianId` | string | Có | `usr_303` | Định danh Kỹ thuật thực hiện. |
| `LocationReviewSummary.technician.displayName` | string | Có | `Phạm Nam` | Tên hiển thị Kỹ thuật thực hiện. |
| `LocationReviewSummary.gpsStatus` | enum | Có | `OUT_OF_RANGE` | `WITHIN_RANGE`, `OUT_OF_RANGE`, `MISSING`. |
| `LocationReviewSummary.distanceMeters` | number \| null | Có | `78.4` | Độ lệch so với vị trí công trình. |
| `LocationReviewSummary.reviewStatus` | enum | Có | `PENDING` | `PENDING`, `APPROVED`, `REJECTED`, `OVERRIDDEN`. |
| `LocationReviewSummary.visitedAt` | DateTime | Có | `2026-12-04T09:00:00+07:00` | Thời điểm kỹ thuật đến. |
| `LocationReview.schedule` | VisitSchedule | Có | Ví dụ đầy đủ tại API 18 | Lịch gắn SiteVisit. |
| `LocationReview.site` | object | Có | `{"siteId":"st_1","address":"12 Nguyễn Trãi, Hà Nội","latitude":21.028,"longitude":105.834}` | Địa chỉ và tọa độ công trình. |
| `LocationReview.site.siteId` | string | Có | `st_1` | Định danh công trình. |
| `LocationReview.site.address` | string | Có | `12 Nguyễn Trãi, Hà Nội` | Địa chỉ công trình. |
| `LocationReview.site.latitude` | number \| null | Có | `21.028` | Vĩ độ công trình, `null` nếu chưa có. |
| `LocationReview.site.longitude` | number \| null | Có | `105.834` | Kinh độ công trình, `null` nếu chưa có. |
| `LocationReview.locationChecks[]` | object[] | Có | `[{"latitude":21.029,"longitude":105.834,"checkedAt":"2026-12-04T09:00:00+07:00","distanceMeters":78.4}]` | Các lần kiểm tra vị trí. |
| `LocationReview.locationChecks[].latitude` | number | Có | `21.029` | Vĩ độ thiết bị ghi nhận. |
| `LocationReview.locationChecks[].longitude` | number | Có | `105.834` | Kinh độ thiết bị ghi nhận. |
| `LocationReview.locationChecks[].checkedAt` | DateTime | Có | `2026-12-04T09:00:00+07:00` | Thời điểm kiểm tra vị trí. |
| `LocationReview.locationChecks[].distanceMeters` | number \| null | Có | `78.4` | Độ lệch so với công trình; `null` nếu không tính được. |
| `LocationReview.technicianConfirmedAt` | DateTime \| null | Có | `2026-12-04T09:05:00+07:00` | Thời điểm Kỹ thuật xác nhận khi GPS thiếu. |
| `LocationDecisionRequest.decision` | enum | Có | `APPROVE` | `APPROVE`, `REJECT`, `OVERRIDE`. |
| `LocationDecisionRequest.reason` | string \| null | Theo điều kiện | `GPS lệch do tín hiệu đô thị` | Bắt buộc với `REJECT` và `OVERRIDE`; với `APPROVE` có thể bỏ hoặc gửi `null`. |
| `LocationDecisionResult.siteVisitId` | string | Có | `sv_801` | SiteVisit được xử lý. |
| `LocationDecisionResult.reviewStatus` | enum | Có | `APPROVED` | Kết quả quyết định. |
| `LocationDecisionResult.visitRecognized` | boolean | Có | `true` | Buổi có được công nhận không. |
| `LocationDecisionResult.decidedBy` | string | Có | `usr_100` | Định danh Admin quyết định. |
| `LocationDecisionResult.decidedAt` | DateTime | Có | `2026-12-04T10:00:00+07:00` | Thời điểm Admin quyết định. |
| `LocationDecisionResult.reason` | string \| null | Có | `GPS lệch do tín hiệu đô thị` | Lý do audit. |
| `VisitFeedback.feedbackId` | string | Có | `fb_901` | Định danh đánh giá. |
| `VisitFeedback.siteVisitId` | string | Có | `sv_801` | Buổi làm việc được đánh giá. |
| `VisitFeedback.projectId` | string | Có | `pj_701` | Dự án được đánh giá. |
| `VisitFeedback.technician` | object | Có | `{"technicianId":"usr_303","displayName":"Phạm Nam"}` | Kỹ thuật được khách đánh giá. |
| `VisitFeedback.customer` | object | Có | `{"customerId":"cus_101","displayName":"Lê Minh"}` | Khách gửi đánh giá. |
| `VisitFeedback.technician.technicianId` | string | Có | `usr_303` | Định danh Kỹ thuật được đánh giá. |
| `VisitFeedback.technician.displayName` | string | Có | `Phạm Nam` | Tên Kỹ thuật được đánh giá. |
| `VisitFeedback.customer.customerId` | string | Có | `cus_101` | Định danh khách gửi đánh giá. |
| `VisitFeedback.customer.displayName` | string | Có | `Lê Minh` | Tên hiển thị khách gửi đánh giá. |
| `VisitFeedback.rating` | integer | Có | `5` | Mức hài lòng từ 1 đến 5. |
| `VisitFeedback.comment` | string \| null | Có | `Làm việc đúng giờ` | Nhận xét tùy chọn. |
| `VisitFeedback.submittedAt` | DateTime | Có | `2026-12-04T12:00:00+07:00` | Thời điểm gửi. |
| `AdminNotification.notificationId` | string | Có | `nt_301` | Định danh notification. |
| `AdminNotification.kind` | enum | Có | `AI_INSTRUCTION_REQUEST` | Loại notification theo miền Admin. |
| `AdminNotification.message` | string | Có | `AI cần chỉ thị cho finding ai_7` | Nội dung hiển thị. |
| `AdminNotification.createdAt` | DateTime | Có | `2026-12-04T09:00:00+07:00` | Thời điểm tạo thông báo. |
| `AdminNotification.sentAt` | DateTime \| null | Có | `2026-12-04T09:00:02+07:00` | Thời điểm gửi; `null` nếu còn trong hàng đợi gửi. |
| `AdminNotification.readAt` | DateTime \| null | Có | `null` | Thời điểm Admin đọc; `null` khi chưa đọc. |
| `AdminNotification.relatedEntityType` | string \| null | Có | `AI_INSTRUCTION_REQUEST` | Loại bản ghi nguồn liên quan. |
| `AdminNotification.relatedEntityId` | string \| null | Có | `ir_80` | Định danh bản ghi nguồn liên quan. |
| `AIReviewFinding.findingId` | string | Có | `ai_701` | Định danh finding. |
| `AIReviewFinding.summary` | string | Có | `Dự án chậm cập nhật tiến độ` | Tóm tắt tình hình. |
| `AIReviewFinding.detectedAt` | DateTime | Có | `2026-12-04T08:30:00+07:00` | Thời điểm phát hiện. |
| `AIReviewFinding.subjectType` | enum | Có | `PROJECT` | `SALE`, `TECHNICIAN`, `CUSTOMER`, `PROJECT`. |
| `AIReviewFinding.subjectId` | string \| null | Có | `pj_701` | Đối tượng liên quan nếu xác định được. |
| `AIReviewFinding.requiresInstruction` | boolean | Có | `true` | AI có cần Admin chỉ thị không. |
| `AIInstructionRequest.requestId` | string | Có | `ir_80` | Định danh yêu cầu chỉ thị. |
| `AIInstructionRequest.finding` | AIReviewFinding | Có | Ví dụ đầy đủ tại API 25 | Finding nguồn. |
| `AIInstructionRequest.question` | string | Có | `Có nên ưu tiên dự án này?` | Câu hỏi AI gửi Admin. |
| `AIInstructionRequest.requestedAt` | DateTime | Có | `2026-12-04T08:31:00+07:00` | Thời điểm yêu cầu. |
| `AIInstructionRequest.status` | enum | Có | `WAITING` | `WAITING` hoặc `ANSWERED`. |
| `AIInstructionRequest.instruction` | AdminInstruction \| null | Có | `null` | Chỉ thị đã ghi nếu đã trả lời. |
| `AdminInstructionCommand.content` | string | Có | `Yêu cầu Sale cập nhật tiến độ trong hôm nay.` | Nội dung không rỗng gửi AI. |
| `AdminInstruction.instructionId` | string | Có | `aii_301` | Định danh chỉ thị đã ghi. |
| `AdminInstruction.requestId` | string | Có | `ir_80` | Yêu cầu được trả lời. |
| `AdminInstruction.content` | string | Có | `Yêu cầu Sale cập nhật tiến độ trong hôm nay.` | Nội dung chỉ thị. |
| `AdminInstruction.issuedBy` | string | Có | `usr_100` | Định danh Admin gửi chỉ thị. |
| `AdminInstruction.issuedAt` | DateTime | Có | `2026-12-04T08:40:00+07:00` | Thời điểm gửi chỉ thị. |

### 4.9. Mô tả tham số theo endpoint

`Path` luôn bắt buộc. Dấu `?` biểu thị query tùy chọn. `page` và `pageSize` tuân giới hạn chung tại [`requests.md`](../core/requests.md). Các body ghi lệnh dùng đúng schema đã nêu ở mục 4.1–4.7; mọi `POST` trong bảng đều phải gửi `Idempotency-Key`.

| STT | Tham số request | Kiểu / giá trị hợp lệ | Bắt buộc và ý nghĩa |
|---:|---|---|---|
| 1 | Không có | — | Gọi với access token; trả phiên Admin của token hiện hành. |
| 2 | Không có | — | Gọi với quyền `GLOBAL`; trả snapshot số liệu tại `asOf`. |
| 3 | `q?`, `page?`, `pageSize?` | string, integer, integer | `q` tìm theo tên/định danh Sale; pagination dùng mặc định chung. |
| 4 | Path `saleId`; `leadId?`, `from?`, `to?`, `page?`, `pageSize?` | string; DateTime cho `from/to` | `saleId` phải thuộc `managedSaleIds` nếu scope là `SALES_MANAGER`; `leadId` giới hạn một hồ sơ khách. |
| 5 | `status?`, `saleId?`, `q?`, `from?`, `to?`, `page?`, `pageSize?` | `PENDING \| APPROVED \| REJECTED \| NEEDS_INFO`; string; DateTime | Lọc theo trạng thái, Sale, mã/tên khách và thời gian gửi; mặc định `PENDING`. |
| 6 | Path `requestId` | string opaque | Định danh yêu cầu tạo hợp đồng; chi tiết có CCCD đầy đủ cho Admin được phép. |
| 7 | Path `requestId`; body `decision`, `reason?` | `APPROVE \| REJECT \| REQUEST_CHANGES`; string \| null | `reason` bắt buộc và không rỗng với `REJECT`/`REQUEST_CHANGES`; body theo `ContractDecisionRequest`. |
| 8 | `q?`, `stage?`, `saleId?`, `technicianId?`, `page?`, `pageSize?` | stage: `HANDOVER \| INITIAL_SURVEY \| CONSTRUCTION_TO_OH \| INSTALLATION \| COMPLETED`; ID/string | Lọc dự án theo giai đoạn, Sale hoặc Kỹ thuật hiện tại; `q` tìm mã/tên/địa chỉ. |
| 9 | Path `projectId` | string opaque | Định danh dự án cần xem chi tiết. |
| 10 | `status?`, `saleId?`, `q?`, `from?`, `to?`, `page?`, `pageSize?` | `SUBMITTED \| ASSIGNED`; string; DateTime | Lọc theo trạng thái bàn giao, Sale, tên chủ nhà/địa chỉ và thời điểm gửi; mặc định `SUBMITTED`. |
| 11 | Path `requestId` | string opaque | Định danh yêu cầu bàn giao cần xem. |
| 12 | `q?`, `page?`, `pageSize?` | string, integer, integer | Tìm tài khoản có vai trò Kỹ thuật còn hiệu lực để phân công. |
| 13 | Path `requestId`; body `technicianId`, `reason?` | ID string; string \| null | `technicianId` bắt buộc; `reason` bắt buộc khi thay Kỹ thuật hiện tại; body theo `AssignmentCommand`. |
| 14 | `status?`, `projectId?`, `technicianId?`, `from?`, `to?`, `page?`, `pageSize?` | `PENDING \| APPROVED \| REJECTED`; ID string; DateTime | Lọc hàng đợi đổi/hủy theo trạng thái, dự án, người gửi lịch và thời điểm; mặc định `PENDING`. |
| 15 | Path `requestId` | string opaque | Định danh yêu cầu đổi/hủy lịch. |
| 16 | Path `requestId`; body `decision`, `reason?`, `replacementSchedule?` | decision: `APPROVE \| REJECT`; replacement gồm `scheduledAt` DateTime và `purpose` enum | `reason` bắt buộc khi từ chối. Khi duyệt `RESCHEDULE`, replacement bắt buộc; với hủy hoặc từ chối phải bỏ hoặc gửi `null`. |
| 17 | `status?`, `projectId?`, `technicianId?`, `from?`, `to?`, `page?`, `pageSize?` | status: `PENDING \| APPROVED \| REJECTED \| OVERRIDDEN`; ID string; DateTime | Lọc ngoại lệ vị trí theo trạng thái xử lý, dự án, Kỹ thuật và thời điểm phát sinh. |
| 18 | Path `siteVisitId` | string opaque | Định danh SiteVisit đang cần xác minh. |
| 19 | Path `siteVisitId`; body `decision`, `reason?` | decision: `APPROVE \| REJECT \| OVERRIDE`; string \| null | `reason` bắt buộc cho `REJECT` và `OVERRIDE`; `OVERRIDE` chỉ Admin `GLOBAL`; body theo `LocationDecisionRequest`. |
| 20 | `projectId?`, `siteVisitId?`, `technicianId?`, `rating?`, `from?`, `to?`, `page?`, `pageSize?` | ID string; rating integer `1..5`; DateTime | Lọc đánh giá khách theo dự án, buổi, Kỹ thuật, số sao và thời điểm gửi. |
| 21 | `kind?`, `isRead?`, `from?`, `to?`, `page?`, `pageSize?` | `CONTRACT_REQUEST \| PROJECT_REQUEST \| SCHEDULE_CHANGE_REQUEST \| LOCATION_REVIEW \| AI_FINDING \| AI_INSTRUCTION_REQUEST`; boolean; DateTime | Lọc theo loại, trạng thái đọc và thời gian tạo. |
| 22 | Path `notificationId` | string opaque | Định danh thông báo cần đánh dấu đã đọc; không có JSON body. |
| 23 | `requiresInstruction?`, `from?`, `to?`, `page?`, `pageSize?` | boolean; DateTime | Lọc tình hình AI cần Admin chỉ thị và khoảng thời gian phát hiện. |
| 24 | Path `findingId` | string opaque | Định danh tình hình AI cần xem. |
| 25 | `status?`, `findingId?`, `from?`, `to?`, `page?`, `pageSize?` | status: `WAITING \| ANSWERED`; ID string; DateTime | Lọc yêu cầu chỉ thị theo trạng thái, finding nguồn và thời điểm gửi; mặc định `WAITING`. |
| 26 | Path `requestId` | string opaque | Định danh yêu cầu chỉ thị AI cần xem. |
| 27 | Path `requestId`; body `content` | string | Nội dung chỉ thị bắt buộc, không rỗng; body theo `AdminInstructionCommand`. |

### 4.10. Account nhân viên

CreateEmployeeRequest gồm displayName, role, password, username tùy chọn và phone tùy chọn. Mật khẩu dài 12–1024 ký tự, chỉ được dùng để tạo Argon2id hash; server không lưu nội dung rõ.

Header `Idempotency-Key` bắt buộc, dài 1–128 ký tự ASCII hiển thị. Key được giới hạn theo actor và operation; cùng request được phát lại kết quả trong 24 giờ, còn payload khác với key cũ trả `409 · ML-REQ-007`.

EmployeeCreated gồm employeeId, displayName, role, username, phone, isActive và createdAt. Không trả password hoặc passwordHash.

displayName phải có nội dung sau khi trim. role chỉ nhận SALE hoặc TECHNICIAN. password dài từ 12 đến 1024 ký tự. Cần ít nhất một định danh username hoặc phone. username tuân định dạng đăng nhập hiện tại; phone được chuẩn hóa E.164.

Auth hiện chỉ lưu role, chưa có adminScope; endpoint yêu cầu account active có role ADMIN.

## 5. Trạng thái và quy tắc xử lý

| Đối tượng | Trạng thái/quy tắc chuẩn |
|---|---|
| Yêu cầu tạo hợp đồng | `PENDING → APPROVED`, `REJECTED` hoặc `NEEDS_INFO`; Sale gửi bổ sung thì `NEEDS_INFO → PENDING`. `APPROVED` là điều kiện để Sale lập lịch ký; `REJECTED` là trạng thái kết thúc. |
| ProjectRequest | `SUBMITTED → ASSIGNED`. Không có bước Admin duyệt/từ chối trước khi phân công. |
| TechnicalAssignment | Lần đầu tạo `ACTIVE`; khi thay kỹ thuật, bản ghi cũ thành `REPLACED`, bản ghi mới thành `ACTIVE`. Không xóa lịch sử. |
| ScheduleChangeRequest | `PENDING → APPROVED` hoặc `REJECTED`. Đổi lịch tạo lịch mới; hủy lịch kết thúc lịch và chuỗi nhắc cũ. |
| LocationReview | Ngưỡng tự động là 50 m. Ngoại lệ chỉ hợp lệ sau quyết định Admin; thiếu GPS cần xác nhận Kỹ thuật trước. |
| VisitFeedback | Rating từ 1 đến 5; chỉ đọc qua Admin API. |
| AIInstructionRequest | `WAITING → ANSWERED`; tối đa một chỉ thị cho mỗi yêu cầu; không tự thi hành. |

## 6. Quy tắc lỗi theo nghiệp vụ

Lỗi trả theo envelope tại [`responses.md`](../core/responses.md). Các mã sau là mã chuẩn từ [`business_codes.md`](../core/business_codes.md); `errors[].field` chỉ rõ trường cần sửa nếu áp dụng.

| Business code | HTTP | Điều kiện trong API Admin |
|---|---:|---|
| `ML-REQ-002` | 422 | Thiếu trường bắt buộc, gồm `reason` khi từ chối lịch/GPS hoặc khi quyết định có điều kiện yêu cầu lý do. |
| `ML-REQ-003` | 422 | Enum, kiểu dữ liệu, khoảng rating hoặc định dạng field không hợp lệ. |
| `ML-REQ-004` | 400 | Path/query sai cú pháp, filter không được hỗ trợ hoặc phân trang ngoài giới hạn. |
| `ML-AUTH-004` | 403 | Tài khoản thiếu quyền Admin hoặc quyền `GLOBAL` cần cho endpoint. |
| `ML-AUTH-005` | 403 | Sale/dự án/bản ghi nằm ngoài phạm vi quản lý được cấp. |
| `ML-RESOURCE-001` | 404 | Không tìm thấy resource trong phạm vi người gọi được phép nhìn thấy. |
| `ML-RESOURCE-003` | 409 | Resource đã được xử lý, không còn trạng thái chờ hoặc command không phù hợp trạng thái hiện tại. |
| `ML-CONTRACT-101` | 409 | Yêu cầu tạo hợp đồng không còn `PENDING`. |
| `ML-CONTRACT-102` | 422 | Từ chối hoặc yêu cầu bổ sung hợp đồng nhưng thiếu lý do. |
| `ML-ASSIGN-101` | 404 | Tài khoản Kỹ thuật được chọn không tồn tại. |
| `ML-ASSIGN-102` | 422 | Tài khoản được chọn không có vai trò Kỹ thuật. |
| `ML-ASSIGN-103` | 409 | Yêu cầu bàn giao chưa gửi hoặc không ở trạng thái có thể phân công. |
| `ML-SCHEDULE-101` | 409 | Yêu cầu đổi/hủy lịch không còn `PENDING`. |
| `ML-SCHEDULE-102` | 422 | Duyệt đổi lịch nhưng thiếu giờ mới hoặc mục đích lịch. |
| `ML-SCHEDULE-103` | 422 | Thời điểm lịch không hợp lệ hoặc không phải thời điểm tương lai. |
| `ML-VISIT-102` | 409 | GPS thiếu nhưng Kỹ thuật chưa xác nhận trước khi Admin duyệt. |
| `ML-VISIT-103` | 422 | Ghi đè GPS nhưng thiếu lý do. |
| `ML-AI-101` | 404 | Yêu cầu chỉ thị AI không tồn tại hoặc không hiển thị trong phạm vi caller. |
| `ML-AI-102` | 409 | Yêu cầu AI đã trả lời hoặc không còn chờ chỉ thị. |
| `ML-AI-103` | 422 | Nội dung chỉ thị rỗng. |

Các lỗi hạ tầng và giao thức dùng mã chung từ core: `ML-REQ-001`, `ML-REQ-005`–`ML-REQ-012` cho format, header, media, dung lượng, idempotency, rate limit, method, content negotiation và timeout nhận request; `ML-AUTH-001`–`ML-AUTH-003` cho xác thực; `ML-RESOURCE-002`/`004` cho trùng resource hoặc xung đột phiên bản; `ML-SYS-001`–`ML-SYS-004` cho lỗi nội bộ và dịch vụ phụ thuộc. HTTP status, retry và envelope của từng mã được chuẩn hóa tại [`responses.md`](../core/responses.md) và [`business_codes.md`](../core/business_codes.md).

Với API 28, thiếu hoặc sai Idempotency-Key trả 400 ML-REQ-009; trùng username hoặc phone trả 409 ML-RESOURCE-002; cùng key nhưng request khác trả 409 ML-REQ-007. Các lỗi xác thực và validation dùng mã chuẩn tại phần trên.

## 7. Truy vết nghiệp vụ

| Nhóm API | Nguồn chính |
|---|---|
| Phiên Admin, phân quyền và tổng quan | ACT-02, Q01, Q13, CL-01 |
| Giám sát Sale | BD B.1–B.4, UC-B01–UC-B09, CL-05–CL-08 |
| Duyệt yêu cầu tạo hợp đồng | BD B.5, UC-B03, AC-03, SD-03, CL-03–CL-04 |
| Bàn giao và phân công kỹ thuật | BD C.1–C.4, UC-C02–UC-C07, AC-04–AC-06, SD-04–SD-06, CL-09–CL-16 |
| Đổi/hủy lịch và GPS | BD D.1–D.3, UC-D01–UC-D06, Q07–Q08, AC-07, SD-07–SD-08, CL-16–CL-18, CL-28 |
| Đánh giá khách hàng | BD D.2, UC-D07, Q09, SD-08.11–SD-08.12, CL-20 |
| Thông báo và trợ lý AI | BD G, UC-G01–UC-G02, AC-10, SD-11, CL-29–CL-35 |

## 8. Ví dụ Request và Response cho từng API

Các request dưới đây dùng HTTPS và mặc định có `Authorization: Bearer <accessToken>` cùng `Accept: application/json`. Với `POST` có body, ví dụ thể hiện `Content-Type` và `Idempotency-Key`; POST không có body chỉ gửi key. Mỗi lệnh mới phải dùng key duy nhất, gửi lại cùng ý định thì giữ nguyên key và payload. Response là JSON envelope chuẩn; giá trị ID và thời gian chỉ có tính minh họa.

### API 01 — Lấy phiên Admin

**Request**

```http
GET /api/v1/admin/session
```

### 4.11. Nhập và phân công Lead hàng loạt

```text
BulkLeadImportRequest {
  "rows": [{
    "phone": "0901234567",
    "fullName": "Nguyễn Văn A",
    "age": 35,
    "address": "Địa chỉ khách hàng",
    "objective": "Lắp thang máy gia đình",
    "initialPotential": "UNKNOWN"
  }]
}

BulkLeadImportResult {
  "createdCount": 1,
  "duplicateCount": 0,
  "invalidCount": 0,
  "results": [{"rowNumber": 1, "status": "CREATED", "leadId": "UUID"}]
}

AssignLeadsRequest {"leadIds": ["UUID"], "saleId": "UUID"}
LeadAssignmentResult {"saleId": "UUID", "saleName": "Tên Sale", "assignedCount": 1, "leadIds": ["UUID"]}
```

`BulkLeadImportResult.results[].status` là `CREATED`, `DUPLICATE` hoặc `INVALID`; dòng lỗi có `message`. File XLSX dùng các cột `phone`, `fullName`, `age`, `address`, `objective`, `initialPotential`. Giá trị tiềm năng được chấp nhận: `HOT`, `WARM`, `COOL`, `COLD`, `UNKNOWN`, `NOT_INTERESTED`.

**Response — HTTP 200**

```json
{
  "success": true,
  "businessCode": "ML-COM-000",
  "message": "Thành công.",
  "data": {
    "adminId": "usr_100",
    "displayName": "Nguyễn An",
    "role": "Admin",
    "adminScope": "GLOBAL",
    "managedSaleIds": [],
    "permissions": [
      "admin:read",
      "project:assign"
    ]
  },
  "meta": {},
  "traceId": "tr_admin_001",
  "errors": []
}
```

### API 02 — Lấy số liệu tổng quan Admin

**Request**

```http
GET /api/v1/admin/overview
```

**Response — HTTP 200**

```json
{
  "success": true,
  "businessCode": "ML-COM-000",
  "message": "Thành công.",
  "data": {
    "pendingContractRequests": 3,
    "pendingProjectRequests": 5,
    "pendingScheduleChangeRequests": 2,
    "pendingLocationReviews": 1,
    "waitingAIInstructionRequests": 4,
    "unreadNotifications": 6,
    "asOf": "2026-12-05T09:30:00+07:00"
  },
  "meta": {},
  "traceId": "tr_admin_002",
  "errors": []
}
```

### API 03 — Danh sách Sale trong phạm vi quản lý

**Request**

```http
GET /api/v1/admin/sales?q=Trần&page=1&pageSize=20
```

**Response — HTTP 200**

```json
{
  "success": true,
  "businessCode": "ML-COM-000",
  "message": "Lấy danh sách thành công.",
  "data": [
    {
      "saleId": "usr_201",
      "displayName": "Trần Bình",
      "leadCount": 18,
      "careEvaluationCount": 12,
      "averageCareScore": 84.5,
      "potentialCounts": {
        "HOT": 2,
        "WARM": 5,
        "COOL": 4,
        "COLD": 3,
        "UNKNOWN": 2,
        "NOT_INTERESTED": 2
      },
      "lastActivityAt": "2026-12-04T15:10:00+07:00"
    }
  ],
  "meta": {
    "pagination": {
      "page": 1,
      "pageSize": 20,
      "total": 1,
      "totalPages": 1
    }
  },
  "traceId": "tr_admin_003",
  "errors": []
}
```

### API 04 — Danh sách đánh giá chăm sóc của Sale

**Request**

```http
GET /api/v1/admin/sales/usr_201/care-evaluations?leadId=ld_901&from=2026-12-01T00:00:00%2B07:00&to=2026-12-05T23:59:59%2B07:00&page=1&pageSize=20
```

**Response — HTTP 200**

```json
{
  "success": true,
  "businessCode": "ML-COM-000",
  "message": "Lấy danh sách thành công.",
  "data": [
    {
      "evaluationId": "ce_301",
      "saleId": "usr_201",
      "leadId": "ld_901",
      "score": 86,
      "maxScore": 100,
      "passed": true,
      "evaluatedAt": "2026-12-04T15:10:00+07:00",
      "criteria": [
        {
          "criterionId": "C01",
          "score": 8,
          "evidenceRefs": [
            {
              "contentRef": "ev_01",
              "excerpt": "Khách xác nhận cần khảo sát.",
              "occurredAt": "2026-12-04T15:00:00+07:00"
            }
          ]
        }
      ]
    }
  ],
  "meta": {
    "pagination": {
      "page": 1,
      "pageSize": 20,
      "total": 1,
      "totalPages": 1
    }
  },
  "traceId": "tr_admin_004",
  "errors": []
}
```

### API 05 — Danh sách yêu cầu tạo hợp đồng

**Request**

```http
GET /api/v1/admin/contract-creation-requests?status=PENDING&saleId=usr_201&q=Lê&page=1&pageSize=20
```

**Response — HTTP 200**

```json
{
  "success": true,
  "businessCode": "ML-COM-000",
  "message": "Lấy danh sách thành công.",
  "data": [
    {
      "requestId": "cr_104",
      "leadId": "ld_901",
      "sale": {
        "saleId": "usr_201",
        "displayName": "Trần Bình"
      },
      "customerName": "Lê Minh",
      "nationalIdMasked": "********1234",
      "serviceName": "Thang máy gia đình",
      "status": "PENDING",
      "submittedAt": "2026-12-04T10:00:00+07:00"
    }
  ],
  "meta": {
    "pagination": {
      "page": 1,
      "pageSize": 20,
      "total": 1,
      "totalPages": 1
    }
  },
  "traceId": "tr_admin_005",
  "errors": []
}
```

### API 06 — Chi tiết yêu cầu tạo hợp đồng

**Request**

```http
GET /api/v1/admin/contract-creation-requests/cr_104
```

**Response — HTTP 200**

```json
{
  "success": true,
  "businessCode": "ML-COM-000",
  "message": "Thành công.",
  "data": {
    "requestId": "cr_104",
    "leadId": "ld_901",
    "sale": {
      "saleId": "usr_201",
      "displayName": "Trần Bình"
    },
    "customerName": "Lê Minh",
    "nationalIdMasked": "********1234",
    "serviceName": "Thang máy gia đình",
    "status": "PENDING",
    "submittedAt": "2026-12-04T10:00:00+07:00",
    "customer": {
      "fullName": "Lê Minh",
      "age": 42,
      "nationalId": "012345678912",
      "address": "12 Nguyễn Trãi, Hà Nội",
      "serviceName": "Thang máy gia đình"
    },
    "decision": {
      "decision": null,
      "reason": null,
      "decidedBy": null,
      "decidedAt": null
    }
  },
  "meta": {},
  "traceId": "tr_admin_006",
  "errors": []
}
```

### API 07 — Ra quyết định cho yêu cầu tạo hợp đồng

**Request**

```http
POST /api/v1/admin/contract-creation-requests/cr_104/decision
Content-Type: application/json; charset=utf-8
Idempotency-Key: 3ed2e39e-901e-4c94-9e3f-000000000007

{"decision":"APPROVE","reason":null}
```

**Response — HTTP 200**

```json
{
  "success": true,
  "businessCode": "ML-CONTRACT-001",
  "message": "Đã duyệt yêu cầu tạo hợp đồng.",
  "data": {
    "request": {
      "requestId": "cr_104",
      "leadId": "ld_901",
      "sale": {
        "saleId": "usr_201",
        "displayName": "Trần Bình"
      },
      "customerName": "Lê Minh",
      "nationalIdMasked": "********1234",
      "serviceName": "Thang máy gia đình",
      "status": "APPROVED",
      "submittedAt": "2026-12-04T10:00:00+07:00",
      "customer": {
        "fullName": "Lê Minh",
        "age": 42,
        "nationalId": "012345678912",
        "address": "12 Nguyễn Trãi, Hà Nội",
        "serviceName": "Thang máy gia đình"
      },
      "decision": {
        "decision": "APPROVE",
        "reason": null,
        "decidedBy": "usr_100",
        "decidedAt": "2026-12-05T09:30:00+07:00"
      }
    },
    "signingAllowed": true
  },
  "meta": {},
  "traceId": "tr_admin_007",
  "errors": []
}
```

### API 08 — Danh sách dự án

**Request**

```http
GET /api/v1/admin/projects?stage=INITIAL_SURVEY&saleId=usr_201&page=1&pageSize=20
```

**Response — HTTP 200**

```json
{
  "success": true,
  "businessCode": "ML-COM-000",
  "message": "Lấy danh sách thành công.",
  "data": [
    {
      "projectId": "pj_701",
      "createdAt": "2026-12-01T08:00:00+07:00",
      "stage": "INITIAL_SURVEY",
      "sale": {
        "saleId": "usr_201",
        "displayName": "Trần Bình"
      },
      "activeAssignment": null,
      "nextVisitSchedule": null
    }
  ],
  "meta": {
    "pagination": {
      "page": 1,
      "pageSize": 20,
      "total": 1,
      "totalPages": 1
    }
  },
  "traceId": "tr_admin_008",
  "errors": []
}
```

### API 09 — Chi tiết dự án

**Request**

```http
GET /api/v1/admin/projects/pj_701
```

**Response — HTTP 200**

```json
{
  "success": true,
  "businessCode": "ML-COM-000",
  "message": "Thành công.",
  "data": {
    "projectId": "pj_701",
    "createdAt": "2026-12-01T08:00:00+07:00",
    "stage": "INITIAL_SURVEY",
    "sale": {
      "saleId": "usr_201",
      "displayName": "Trần Bình"
    },
    "activeAssignment": null,
    "nextVisitSchedule": null,
    "ownerDetails": {
      "fullName": "Lê Minh",
      "phone": "0901234567",
      "address": "12 Nguyễn Trãi, Hà Nội",
      "age": 42,
      "nationalId": "012345678912",
      "serviceName": "Thang máy gia đình",
      "notes": "Nhà đang hoàn thiện"
    },
    "sites": [
      {
        "siteId": "st_1",
        "address": "12 Nguyễn Trãi, Hà Nội",
        "latitude": 21.028,
        "longitude": 105.834
      }
    ],
    "projectRequests": [],
    "assignmentHistory": []
  },
  "meta": {},
  "traceId": "tr_admin_009",
  "errors": []
}
```

### API 10 — Hàng đợi yêu cầu bàn giao dự án

**Request**

```http
GET /api/v1/admin/project-requests?status=SUBMITTED&saleId=usr_201&page=1&pageSize=20
```

**Response — HTTP 200**

```json
{
  "success": true,
  "businessCode": "ML-COM-000",
  "message": "Lấy danh sách thành công.",
  "data": [
    {
      "requestId": "pr_401",
      "projectId": "pj_701",
      "sale": {
        "saleId": "usr_201",
        "displayName": "Trần Bình"
      },
      "ownerName": "Lê Minh",
      "address": "12 Nguyễn Trãi, Hà Nội",
      "status": "SUBMITTED",
      "submittedAt": "2026-12-04T12:00:00+07:00"
    }
  ],
  "meta": {
    "pagination": {
      "page": 1,
      "pageSize": 20,
      "total": 1,
      "totalPages": 1
    }
  },
  "traceId": "tr_admin_010",
  "errors": []
}
```

### API 11 — Chi tiết yêu cầu bàn giao

**Request**

```http
GET /api/v1/admin/project-requests/pr_401
```

**Response — HTTP 200**

```json
{
  "success": true,
  "businessCode": "ML-COM-000",
  "message": "Thành công.",
  "data": {
    "requestId": "pr_401",
    "projectId": "pj_701",
    "sale": {
      "saleId": "usr_201",
      "displayName": "Trần Bình"
    },
    "ownerName": "Lê Minh",
    "address": "12 Nguyễn Trãi, Hà Nội",
    "status": "SUBMITTED",
    "submittedAt": "2026-12-04T12:00:00+07:00",
    "ownerDetails": {
      "fullName": "Lê Minh",
      "phone": "0901234567",
      "address": "12 Nguyễn Trãi, Hà Nội",
      "age": 42,
      "nationalId": "012345678912",
      "serviceName": "Thang máy gia đình",
      "notes": "Nhà đang hoàn thiện"
    },
    "assignment": null
  },
  "meta": {},
  "traceId": "tr_admin_011",
  "errors": []
}
```

### API 12 — Danh sách kỹ thuật có thể phân công

**Request**

```http
GET /api/v1/admin/technicians?q=Phạm&page=1&pageSize=20
```

**Response — HTTP 200**

```json
{
  "success": true,
  "businessCode": "ML-COM-000",
  "message": "Lấy danh sách thành công.",
  "data": [
    {
      "technicianId": "usr_303",
      "displayName": "Phạm Nam"
    }
  ],
  "meta": {
    "pagination": {
      "page": 1,
      "pageSize": 20,
      "total": 1,
      "totalPages": 1
    }
  },
  "traceId": "tr_admin_012",
  "errors": []
}
```

### API 13 — Phân công kỹ thuật lần đầu

**Request**

```http
POST /api/v1/admin/project-requests/pr_401/assignments
Content-Type: application/json; charset=utf-8
Idempotency-Key: 3ed2e39e-901e-4c94-9e3f-000000000013

{"technicianId":"usr_303","reason":null}
```

**Response — HTTP 201**

```json
{
  "success": true,
  "businessCode": "ML-ASSIGN-001",
  "message": "Đã phân công kỹ thuật.",
  "data": {
    "activeAssignment": {
      "assignmentId": "as_203",
      "requestId": "pr_401",
      "projectId": "pj_701",
      "technician": {
        "technicianId": "usr_303",
        "displayName": "Phạm Nam"
      },
      "assignedBy": "usr_100",
      "assignedAt": "2026-12-05T09:30:00+07:00",
      "status": "ACTIVE",
      "reason": null
    },
    "previousAssignment": null
  },
  "meta": {},
  "traceId": "tr_admin_013",
  "errors": []
}
```

### API 14 — Hàng đợi yêu cầu đổi/hủy lịch

**Request**

```http
GET /api/v1/admin/visit-schedule-change-requests?status=PENDING&projectId=pj_701&page=1&pageSize=20
```

**Response — HTTP 200**

```json
{
  "success": true,
  "businessCode": "ML-COM-000",
  "message": "Lấy danh sách thành công.",
  "data": [
    {
      "requestId": "scr_101",
      "scheduleId": "vs_501",
      "projectId": "pj_701",
      "requestedAction": "RESCHEDULE",
      "status": "PENDING",
      "requestedAt": "2026-12-04T14:00:00+07:00",
      "requester": {
        "userId": "usr_303",
        "displayName": "Phạm Nam",
        "role": "Technician"
      }
    }
  ],
  "meta": {
    "pagination": {
      "page": 1,
      "pageSize": 20,
      "total": 1,
      "totalPages": 1
    }
  },
  "traceId": "tr_admin_014",
  "errors": []
}
```

### API 15 — Chi tiết yêu cầu đổi/hủy lịch

**Request**

```http
GET /api/v1/admin/visit-schedule-change-requests/scr_101
```

**Response — HTTP 200**

```json
{
  "success": true,
  "businessCode": "ML-COM-000",
  "message": "Thành công.",
  "data": {
    "requestId": "scr_101",
    "scheduleId": "vs_501",
    "projectId": "pj_701",
    "requestedAction": "RESCHEDULE",
    "status": "PENDING",
    "requestedAt": "2026-12-04T14:00:00+07:00",
    "requester": {
      "userId": "usr_303",
      "displayName": "Phạm Nam",
      "role": "Technician"
    },
    "reason": "Công trình chưa sẵn sàng",
    "requestedDateTime": "2026-12-10T09:00:00+07:00",
    "originalSchedule": {
      "scheduleId": "vs_501",
      "siteId": "st_1",
      "projectId": "pj_701",
      "technicianId": "usr_303",
      "scheduledAt": "2026-12-08T09:00:00+07:00",
      "purpose": "CONSTRUCTION_CHECK",
      "status": "SCHEDULED",
      "replacesScheduleId": null
    }
  },
  "meta": {},
  "traceId": "tr_admin_015",
  "errors": []
}
```

### API 16 — Duyệt đổi lịch

**Request**

```http
POST /api/v1/admin/visit-schedule-change-requests/scr_101/decision
Content-Type: application/json; charset=utf-8
Idempotency-Key: 3ed2e39e-901e-4c94-9e3f-000000000016

{"decision":"APPROVE","reason":null,"replacementSchedule":{"scheduledAt":"2026-12-10T09:00:00+07:00","purpose":"CONSTRUCTION_CHECK"}}
```

**Response — HTTP 200**

```json
{
  "success": true,
  "businessCode": "ML-SCHEDULE-002",
  "message": "Đã duyệt đổi lịch.",
  "data": {
    "request": {
      "requestId": "scr_101",
      "scheduleId": "vs_501",
      "projectId": "pj_701",
      "requestedAction": "RESCHEDULE",
      "status": "APPROVED",
      "requestedAt": "2026-12-04T14:00:00+07:00",
      "requester": {
        "userId": "usr_303",
        "displayName": "Phạm Nam",
        "role": "Technician"
      }
    },
    "originalSchedule": {
      "scheduleId": "vs_501",
      "siteId": "st_1",
      "projectId": "pj_701",
      "technicianId": "usr_303",
      "scheduledAt": "2026-12-08T09:00:00+07:00",
      "purpose": "CONSTRUCTION_CHECK",
      "status": "SUPERSEDED",
      "replacesScheduleId": null
    },
    "replacementSchedule": {
      "scheduleId": "vs_502",
      "siteId": "st_1",
      "projectId": "pj_701",
      "technicianId": "usr_303",
      "scheduledAt": "2026-12-10T09:00:00+07:00",
      "purpose": "CONSTRUCTION_CHECK",
      "status": "SCHEDULED",
      "replacesScheduleId": "vs_501"
    },
    "reminderSeries": {
      "status": "ACTIVE",
      "dayCount": 3
    }
  },
  "meta": {},
  "traceId": "tr_admin_016",
  "errors": []
}
```

### API 17 — Hàng đợi xác minh vị trí cần Admin xử lý

**Request**

```http
GET /api/v1/admin/site-visit-location-reviews?status=PENDING&projectId=pj_701&page=1&pageSize=20
```

**Response — HTTP 200**

```json
{
  "success": true,
  "businessCode": "ML-COM-000",
  "message": "Lấy danh sách thành công.",
  "data": [
    {
      "siteVisitId": "sv_801",
      "projectId": "pj_701",
      "siteId": "st_1",
      "technician": {
        "technicianId": "usr_303",
        "displayName": "Phạm Nam"
      },
      "gpsStatus": "OUT_OF_RANGE",
      "distanceMeters": 78.4,
      "reviewStatus": "PENDING",
      "visitedAt": "2026-12-04T09:00:00+07:00"
    }
  ],
  "meta": {
    "pagination": {
      "page": 1,
      "pageSize": 20,
      "total": 1,
      "totalPages": 1
    }
  },
  "traceId": "tr_admin_017",
  "errors": []
}
```

### API 18 — Chi tiết ngoại lệ vị trí

**Request**

```http
GET /api/v1/admin/site-visit-location-reviews/sv_801
```

**Response — HTTP 200**

```json
{
  "success": true,
  "businessCode": "ML-COM-000",
  "message": "Thành công.",
  "data": {
    "siteVisitId": "sv_801",
    "projectId": "pj_701",
    "siteId": "st_1",
    "technician": {
      "technicianId": "usr_303",
      "displayName": "Phạm Nam"
    },
    "gpsStatus": "OUT_OF_RANGE",
    "distanceMeters": 78.4,
    "reviewStatus": "PENDING",
    "visitedAt": "2026-12-04T09:00:00+07:00",
    "schedule": {
      "scheduleId": "vs_501",
      "siteId": "st_1",
      "projectId": "pj_701",
      "technicianId": "usr_303",
      "scheduledAt": "2026-12-04T09:00:00+07:00",
      "purpose": "INITIAL_SURVEY",
      "status": "SCHEDULED",
      "replacesScheduleId": null
    },
    "site": {
      "siteId": "st_1",
      "address": "12 Nguyễn Trãi, Hà Nội",
      "latitude": 21.028,
      "longitude": 105.834
    },
    "locationChecks": [
      {
        "latitude": 21.029,
        "longitude": 105.834,
        "checkedAt": "2026-12-04T09:00:00+07:00",
        "distanceMeters": 78.4
      }
    ],
    "technicianConfirmedAt": null
  },
  "meta": {},
  "traceId": "tr_admin_018",
  "errors": []
}
```

### API 19 — Duyệt ngoại lệ vị trí SiteVisit

**Request**

```http
POST /api/v1/admin/site-visit-location-reviews/sv_801/decision
Content-Type: application/json; charset=utf-8
Idempotency-Key: 3ed2e39e-901e-4c94-9e3f-000000000019

{"decision":"APPROVE","reason":null}
```

**Response — HTTP 200**

```json
{
  "success": true,
  "businessCode": "ML-VISIT-002",
  "message": "Đã duyệt ngoại lệ vị trí.",
  "data": {
    "siteVisitId": "sv_801",
    "reviewStatus": "APPROVED",
    "visitRecognized": true,
    "decidedBy": "usr_100",
    "decidedAt": "2026-12-05T09:30:00+07:00",
    "reason": null
  },
  "meta": {},
  "traceId": "tr_admin_019",
  "errors": []
}
```

### API 20 — Danh sách đánh giá SiteVisit

**Request**

```http
GET /api/v1/admin/visit-feedback?projectId=pj_701&rating=5&page=1&pageSize=20
```

**Response — HTTP 200**

```json
{
  "success": true,
  "businessCode": "ML-COM-000",
  "message": "Lấy danh sách thành công.",
  "data": [
    {
      "feedbackId": "fb_901",
      "siteVisitId": "sv_801",
      "projectId": "pj_701",
      "technician": {
        "technicianId": "usr_303",
        "displayName": "Phạm Nam"
      },
      "customer": {
        "customerId": "cus_101",
        "displayName": "Lê Minh"
      },
      "rating": 5,
      "comment": "Làm việc đúng giờ.",
      "submittedAt": "2026-12-04T12:00:00+07:00"
    }
  ],
  "meta": {
    "pagination": {
      "page": 1,
      "pageSize": 20,
      "total": 1,
      "totalPages": 1
    }
  },
  "traceId": "tr_admin_020",
  "errors": []
}
```

### API 21 — Danh sách thông báo Admin

**Request**

```http
GET /api/v1/admin/notifications?kind=AI_INSTRUCTION_REQUEST&isRead=false&page=1&pageSize=20
```

**Response — HTTP 200**

```json
{
  "success": true,
  "businessCode": "ML-COM-000",
  "message": "Lấy danh sách thành công.",
  "data": [
    {
      "notificationId": "nt_301",
      "kind": "AI_INSTRUCTION_REQUEST",
      "message": "AI cần chỉ thị cho finding ai_701.",
      "createdAt": "2026-12-04T09:00:00+07:00",
      "sentAt": "2026-12-04T09:00:02+07:00",
      "readAt": null,
      "relatedEntityType": "AI_INSTRUCTION_REQUEST",
      "relatedEntityId": "ir_80"
    }
  ],
  "meta": {
    "pagination": {
      "page": 1,
      "pageSize": 20,
      "total": 1,
      "totalPages": 1
    }
  },
  "traceId": "tr_admin_021",
  "errors": []
}
```

### API 22 — Đánh dấu thông báo đã đọc

**Request**

```http
POST /api/v1/admin/notifications/nt_301/read
Idempotency-Key: 3ed2e39e-901e-4c94-9e3f-000000000022
```

Body không có; `Content-Type` không được gửi.

**Response — HTTP 200**

```json
{
  "success": true,
  "businessCode": "ML-NOTIFY-002",
  "message": "Đã đánh dấu thông báo đã đọc.",
  "data": {
    "notificationId": "nt_301",
    "kind": "AI_INSTRUCTION_REQUEST",
    "message": "AI cần chỉ thị cho finding ai_701.",
    "createdAt": "2026-12-04T09:00:00+07:00",
    "sentAt": "2026-12-04T09:00:02+07:00",
    "readAt": "2026-12-05T09:30:00+07:00",
    "relatedEntityType": "AI_INSTRUCTION_REQUEST",
    "relatedEntityId": "ir_80"
  },
  "meta": {},
  "traceId": "tr_admin_022",
  "errors": []
}
```

### API 23 — Danh sách tình hình AI phát hiện

**Request**

```http
GET /api/v1/admin/ai/findings?requiresInstruction=true&page=1&pageSize=20
```

**Response — HTTP 200**

```json
{
  "success": true,
  "businessCode": "ML-COM-000",
  "message": "Lấy danh sách thành công.",
  "data": [
    {
      "findingId": "ai_701",
      "summary": "Dự án chậm cập nhật tiến độ.",
      "detectedAt": "2026-12-04T08:30:00+07:00",
      "subjectType": "PROJECT",
      "subjectId": "pj_701",
      "requiresInstruction": true
    }
  ],
  "meta": {
    "pagination": {
      "page": 1,
      "pageSize": 20,
      "total": 1,
      "totalPages": 1
    }
  },
  "traceId": "tr_admin_023",
  "errors": []
}
```

### API 24 — Chi tiết tình hình AI

**Request**

```http
GET /api/v1/admin/ai/findings/ai_701
```

**Response — HTTP 200**

```json
{
  "success": true,
  "businessCode": "ML-COM-000",
  "message": "Thành công.",
  "data": {
    "findingId": "ai_701",
    "summary": "Dự án chậm cập nhật tiến độ.",
    "detectedAt": "2026-12-04T08:30:00+07:00",
    "subjectType": "PROJECT",
    "subjectId": "pj_701",
    "requiresInstruction": true
  },
  "meta": {},
  "traceId": "tr_admin_024",
  "errors": []
}
```

### API 25 — Danh sách yêu cầu chỉ thị AI

**Request**

```http
GET /api/v1/admin/ai/instruction-requests?status=WAITING&findingId=ai_701&page=1&pageSize=20
```

**Response — HTTP 200**

```json
{
  "success": true,
  "businessCode": "ML-COM-000",
  "message": "Lấy danh sách thành công.",
  "data": [
    {
      "requestId": "ir_80",
      "finding": {
        "findingId": "ai_701",
        "summary": "Dự án chậm cập nhật tiến độ.",
        "detectedAt": "2026-12-04T08:30:00+07:00",
        "subjectType": "PROJECT",
        "subjectId": "pj_701",
        "requiresInstruction": true
      },
      "question": "Có nên ưu tiên dự án này?",
      "requestedAt": "2026-12-04T08:31:00+07:00",
      "status": "WAITING",
      "instruction": null
    }
  ],
  "meta": {
    "pagination": {
      "page": 1,
      "pageSize": 20,
      "total": 1,
      "totalPages": 1
    }
  },
  "traceId": "tr_admin_025",
  "errors": []
}
```

### API 26 — Chi tiết yêu cầu chỉ thị AI

**Request**

```http
GET /api/v1/admin/ai/instruction-requests/ir_80
```

**Response — HTTP 200**

```json
{
  "success": true,
  "businessCode": "ML-COM-000",
  "message": "Thành công.",
  "data": {
    "requestId": "ir_80",
    "finding": {
      "findingId": "ai_701",
      "summary": "Dự án chậm cập nhật tiến độ.",
      "detectedAt": "2026-12-04T08:30:00+07:00",
      "subjectType": "PROJECT",
      "subjectId": "pj_701",
      "requiresInstruction": true
    },
    "question": "Có nên ưu tiên dự án này?",
    "requestedAt": "2026-12-04T08:31:00+07:00",
    "status": "WAITING",
    "instruction": null
  },
  "meta": {},
  "traceId": "tr_admin_026",
  "errors": []
}
```

### API 27 — Gửi chỉ thị cho AI

**Request**

```http
POST /api/v1/admin/ai/instruction-requests/ir_80/instructions
Content-Type: application/json; charset=utf-8
Idempotency-Key: 3ed2e39e-901e-4c94-9e3f-000000000027

{"content":"Yêu cầu Sale cập nhật tiến độ trong hôm nay."}
```

**Response — HTTP 201**

```json
{
  "success": true,
  "businessCode": "ML-AI-003",
  "message": "Đã ghi nhận và chuyển chỉ thị cho AI tiếp nhận.",
  "data": {
    "instructionId": "aii_301",
    "requestId": "ir_80",
    "content": "Yêu cầu Sale cập nhật tiến độ trong hôm nay.",
    "issuedBy": "usr_100",
    "issuedAt": "2026-12-05T09:30:00+07:00"
  },
  "meta": {},
  "traceId": "tr_admin_027",
  "errors": []
}
```

### API 28 — Tạo account nhân viên

Request:

    POST /api/v1/admin/employees
    Authorization: Bearer <accessToken>
    Content-Type: application/json; charset=utf-8
    Idempotency-Key: 03c6a7f1-22f5-4aa0-b7c6-6b38f25ca028

    {
      "displayName": "Nguyễn Hoàng Nam",
      "role": "TECHNICIAN",
      "username": "hoang.nam",
      "phone": "0901234567",
      "password": "initial-password-12"
    }

Response — HTTP 201:

    {
      "success": true,
      "businessCode": "ML-COM-001",
      "message": "Đã tạo nhân viên.",
      "data": {
        "employeeId": "550e8400-e29b-41d4-a716-446655440000",
        "displayName": "Nguyễn Hoàng Nam",
        "role": "TECHNICIAN",
        "username": "hoang.nam",
        "phone": "+84901234567",
        "isActive": true,
        "createdAt": "2026-12-24T09:30:00+07:00"
      },
      "meta": {},
      "traceId": "tr_admin_028",
      "errors": []
    }

## 9. Nguyên tắc triển khai

- Dùng đúng method và path đã định nghĩa; không trả CCCD đầy đủ trong danh sách.
- Kiểm tra quyền trên server cho từng request; không dựa vào việc ẩn nút trên giao diện.
- Ghi audit event trong cùng giao dịch với quyết định, phân công, đọc thông báo hoặc chỉ thị.
- Gửi thông báo cho các bên liên quan sau khi giao dịch nghiệp vụ được ghi thành công; lỗi gửi thông báo không hoàn tác quyết định đã lưu và phải được xử lý bởi cơ chế gửi lại nội bộ.
- Các bộ lập lịch nhắc, AI scan và gửi thông báo tự động là xử lý nội bộ; Admin API cung cấp dữ liệu để xem và trả lời, không vận hành các tiến trình nền này trực tiếp.
