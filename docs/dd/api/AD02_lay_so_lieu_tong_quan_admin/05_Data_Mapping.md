---
title: "Data Mapping"
order: 5
dd_id: "AD02"
api_name: "Lấy số liệu tổng quan Admin"
source_sheet: "3. Data mapping"
status: "Draft — Needs Confirmation"
---

# Data Mapping

## Flow xử lý data

## 0. Check quyền

### 0.1. Nhận request context

- `Authorization`: Bearer token của caller; bắt buộc trên endpoint được bảo vệ.
- `Accept`: phải cho phép application/json.
- `X-Trace-Id`: nhận từ client nếu có; nếu không thì lớp response sinh trace ID.
- Path parameter: không có.
- Query parameter: không có; query không được công bố trả `ML-REQ-004`.
- Request body: không có.
- `Content-Type`: không gửi vì request không có body.
- `Idempotency-Key`: không áp dụng cho `GET` chỉ đọc.

### 0.2. Query/check quyền

| Target table/API | Column/Field | Condition/Value | Remarks |
|---|---|---|---|
| Dịch vụ xác thực Meta Lift | Bearer token | Token hiện hành hợp lệ | Cách phân giải token chưa mô tả trong contract AD02 |
| Principal hiện hành | Role | Role phải là Admin | Kiểm tra ở server |
| `Authorization` context | `adminScope` | Phải bằng `GLOBAL` | `DIRECT` theo contract API 02 |

### 0.3. Check kết quả

- Thiếu token trả 401 `ML-AUTH-001`.
- Token sai, hết hạn hoặc bị thu hồi trả 401 `ML-AUTH-002`.
- Tài khoản bị vô hiệu hóa hoặc phiên không còn hợp lệ trả 401 `ML-AUTH-003`.
- Caller không có role Admin trả 403 `ML-AUTH-004`.
- Caller là Admin nhưng không có scope `GLOBAL` trả 403 `ML-AUTH-004`.
- Các nhánh lỗi được ghi tại [06_Error.md](./06_Error.md).

## 1. Validate data input

### 1.1. Check method và header

- Method phải là `GET`; method khác trả `ML-REQ-010`.
- `Accept` phải cho phép application/json; nếu không trả `ML-REQ-011`.
- `X-Trace-Id` là tùy chọn.

### 1.2. Check request shape

- Endpoint không khai báo path parameter.
- Endpoint không khai báo query parameter; query không hỗ trợ trả `ML-REQ-004`.
- Endpoint không nhận body.
- Không yêu cầu `Content-Type` hoặc `Idempotency-Key`.
- Không có field input để kiểm tra required, enum, length hoặc nullability.

## 2. Get thông tin

### 2.1. Query và nguồn đếm

| Query ID | Mục đích | Kiểu | Target / nguồn | Điều kiện hoặc phép đếm | Basis / trạng thái |
|---|---|---|---|---|---|
| `Q-01` | Đếm yêu cầu tạo hợp đồng đang chờ | COUNT | `SOURCE_REQUIRED` | Chưa xác định entity và điều kiện trạng thái chờ duyệt | API contract `DIRECT`; physical source `SOURCE_REQUIRED` |
| `Q-02` | Đếm yêu cầu bàn giao đang chờ phân công | COUNT | `metalift.project_requests` AS pr (candidate) | `submitted_at` có giá trị và không có technical_assignment liên kết theo `project_request_id` | `DERIVED`; DDL candidate chưa áp dụng |
| `Q-03` | Đếm yêu cầu đổi/hủy lịch đang chờ | COUNT | `SOURCE_REQUIRED` | Chưa xác định entity và trạng thái còn chờ Admin duyệt | API contract `DIRECT`; physical source `SOURCE_REQUIRED` |
| `Q-04` | Đếm ngoại lệ vị trí cần Admin xử lý | COUNT | `SOURCE_REQUIRED` | `LocationCheck` có kết quả nhưng thiếu trạng thái review còn chờ/đã xử lý | API contract `DIRECT`; physical source `SOURCE_REQUIRED` |
| `Q-05` | Đếm yêu cầu chỉ thị AI đang chờ | COUNT | `metalift.ai_instruction_requests` AS air (candidate) | Không có admin_instruction liên kết theo `ai_instruction_request_id` | `DERIVED`; DDL candidate chưa áp dụng |
| `Q-06` | Đếm thông báo chưa đọc | COUNT | `SOURCE_REQUIRED` | Không có cột/trạng thái read để lọc | API contract `DIRECT`; physical source `SOURCE_REQUIRED` |
| `Q-07` | Gán thời điểm snapshot | System time | Lớp tổng hợp / đồng hồ hệ thống | Thời điểm snapshot được tạo; serialize `DateTime` có offset | `DERIVED`; contract yêu cầu `asOf` nhưng chưa chốt mức nhất quán |

### 2.2. Query columns

Mỗi dòng là một cột vật lý riêng. Tên dưới đây thuộc DDL ứng viên và không chứng minh schema đã được áp dụng.

| Query ID | Target table | Column | Mục đích | Remarks |
|---|---|---|---|---|
| `Q-02` | `metalift.project_requests` AS pr | `pr.id` | Định danh duy nhất để đếm `ProjectRequest` | Candidate primary key |
| `Q-02` | `metalift.project_requests` AS pr | `pr.submitted_at` | Chỉ giữ yêu cầu đã gửi Admin | Không phải trạng thái pending |
| `Q-02` | `metalift.technical_assignments` AS ta | `ta.project_request_id` | Kiểm tra đã có phân công liên kết chưa | Candidate foreign key; không có trạng thái current/history |
| `Q-05` | `metalift.ai_instruction_requests` AS air | `air.id` | Định danh yêu cầu chỉ thị cần đếm | Candidate primary key |
| `Q-05` | `metalift.admin_instructions` AS ai | `ai.ai_instruction_request_id` | Kiểm tra đã có chỉ thị trả lời chưa | Candidate unique foreign key |
| `Q-01` | `SOURCE_REQUIRED` | Chưa xác định | Nguồn đếm yêu cầu hợp đồng đang chờ | Không suy ra `SigningRecord` |
| `Q-03` | `SOURCE_REQUIRED` | Chưa xác định | Nguồn đếm yêu cầu đổi/hủy lịch đang chờ | Không có entity yêu cầu trong model/DDL |
| `Q-04` | `SOURCE_REQUIRED` | Chưa xác định | Nguồn xác định review `LocationCheck` còn chờ | Không tự tạo cột review state |
| `Q-06` | `SOURCE_REQUIRED` | Chưa xác định | Nguồn xác định `Notification` đã đọc | Không tự tạo read_at hoặc read status |

### 2.3. JOIN / liên kết

| Target table | Join condition | Join type |
|---|---|---|
| `metalift.project_requests` AS pr | `N/A` | BASE |
| `metalift.technical_assignments` AS ta | `ta.project_request_id` = `pr.id` | Anti-join bằng NOT EXISTS |
| `metalift.ai_instruction_requests` AS air | `N/A` | BASE |
| `metalift.admin_instructions` AS ai | `ai.ai_instruction_request_id` = `air.id` | Anti-join bằng NOT EXISTS |

### 2.4. WHERE và phép đếm

- `Q-02`: `pr.submitted_at` IS NOT NULL.
- `Q-02`: không tồn tại bản ghi ta có `ta.project_request_id` = `pr.id`.
- `Q-05`: không tồn tại bản ghi ai có `ai.ai_instruction_request_id` = `air.id`.
- `Q-01`, `Q-03`, `Q-04` và `Q-06`: `SOURCE_REQUIRED`; không thể khóa điều kiện lọc.
- `Q-07`: ghi nhận thời điểm snapshot; không thay thế thời điểm tạo hoặc cập nhật dữ liệu nguồn.

### 2.5. Biểu diễn truy vấn suy diễn

Truy vấn dưới đây chỉ minh họa cách đếm từ DDL ứng viên, không phải truy vấn đã chạy hoặc schema đã phê duyệt.

~~~sql
SELECT COUNT(*) AS pending_project_requests
FROM metalift.project_requests AS pr
WHERE pr.submitted_at IS NOT NULL
  AND NOT EXISTS (
      SELECT 1
      FROM metalift.technical_assignments AS ta
      WHERE ta.project_request_id = pr.id
  );
~~~

~~~sql
SELECT COUNT(*) AS waiting_ai_instruction_requests
FROM metalift.ai_instruction_requests AS air
WHERE NOT EXISTS (
    SELECT 1
    FROM metalift.admin_instructions AS ai
    WHERE ai.ai_instruction_request_id = air.id
);
~~~

### 2.6. ORDER BY và snapshot

- ORDER BY: `N/A` — API chỉ trả các giá trị aggregate, không trả danh sách bản ghi.
- Pagination: `N/A`.
- Contract mô tả response là snapshot tại `asOf`.
- Isolation level, cutoff cho từng nguồn và đảm bảo tất cả bộ đếm cùng một snapshot chưa được xác định.
- Trước khi thiết kế có thể triển khai, phải xác định nguồn cho cả sáu bộ đếm. Không thay nguồn chưa biết bằng số 0.

## 3. Insert/Update thông tin

### 3.1. Target table

- `N/A` — `READ-ONLY` API.

### 3.2. Conditions

- Không có điều kiện ghi dữ liệu.

### 3.3. Items update/insert

- Không có mutation; xem [07_table.md](./07_table.md).

### 3.4. Parameters

- `N/A` — `READ-ONLY` API.

## 4. Check kết quả và map response

### 4.1. Thành công

- HTTP status = 200.
- `businessCode` = `ML-COM-000`.
- Map từng response field theo [04_Response.md](./04_Response.md).
- data chứa đủ sáu số nguyên và `asOf`.
- meta là object rỗng; errors là mảng rỗng.
- `traceId` dùng `X-Trace-Id` đã nhận hoặc mã do lớp response tạo.

### 4.2. Lỗi hệ thống

- Lỗi nội bộ không phân loại được trả 500 `ML-SYS-001`.
- Meta Lift hoặc nguồn dịch vụ bắt buộc tạm không sẵn sàng trả 503 `ML-SYS-002` theo chuẩn dùng chung.
- Không có nguồn đã xác nhận để ánh xạ lỗi riêng cho một bảng; lỗi kỹ thuật không được trả về như bộ đếm 0.
- `errors[].field` = path nếu lỗi gắn với field; nếu không, null.
- `errors[].code` = business code của nhánh trong [06_Error.md](./06_Error.md).
- `errors[].message` = thông báo ngắn gọn, không chứa stack trace, SQL hoặc bí mật.
- `errors[].rejectedValue` chỉ trả nếu tồn tại và an toàn.

### 4.3. Lỗi request và quyền

- Lỗi xác thực, quyền, method, Accept và query được ánh xạ theo [06_Error.md](./06_Error.md).
- API không có validation cho path hoặc body field vì không khai báo các field này.

### 4.4. Map response

- `data.pendingContractRequests` = số yêu cầu tạo hợp đồng đang chờ theo nguồn vật lý cần xác định.
- `data.pendingProjectRequests` = số `ProjectRequest` đã gửi chưa có `TechnicalAssignment` liên kết, theo cách suy diễn đang ghi nhận.
- `data.pendingScheduleChangeRequests` = số yêu cầu đổi/hủy lịch đang chờ theo nguồn vật lý cần xác định.
- `data.pendingLocationReviews` = số ngoại lệ GPS đang chờ Admin theo nguồn trạng thái cần xác định.
- `data.waitingAIInstructionRequests` = số `AIInstructionRequest` chưa có `AdminInstruction` liên kết, theo cách suy diễn đang ghi nhận.
- `data.unreadNotifications` = số `Notification` chưa đọc theo trạng thái đọc cần xác định.
- `data.asOf` = thời điểm snapshot; định dạng `DateTime` ISO 8601 có offset.
- Không trả partial data hoặc thay `SOURCE_REQUIRED` bằng 0 trong thiết kế này; hành vi khi một nguồn không đọc được cần được chốt khi nguồn dữ liệu được xác định.
