---
title: "Data Mapping"
order: 5
dd_id: "AD01"
api_name: "Lấy phiên và quyền Admin hiện tại"
source_sheet: "3. Data mapping"
status: "Draft — Needs Confirmation"
---

# Data Mapping

## Flow xử lý data

## 0. Check quyền

### 0.1. Thực hiện check quyền

- Lấy Bearer token từ header Authorization.
- Xác minh token và trạng thái phiên qua dịch vụ xác thực chung Meta Lift theo contract Admin.
- Lấy principal hiện hành từ kết quả xác thực; cấu trúc claim/token chưa được nguồn định nghĩa.
- principalAccountId: ID account logic của principal xác thực; không khẳng định tên claim.
- accountProfile: bản ghi profile được đọc theo principalAccountId.
- adminAuthorizationContext: scope và danh sách Sale được giao của Admin.
- effectivePermissions: quyền hiệu lực do policy server phân giải.
- traceId: X-Trace-Id nhận vào hoặc mã tương quan do server tạo.
- Yêu cầu principal có role Admin.
- Cho phép adminScope GLOBAL hoặc SALES_MANAGER với endpoint phiên.
- Không dùng permissions trong response để thay cho authorization check ở các request khác.
- Nguồn chi tiết RBAC, đăng nhập và nhật ký còn mở theo Q13; các bước không có wire contract được đánh dấu DERIVED.

### 0.2. Query/check quyền

| Target table/API | Column/Field | Condition/Value | Remarks |
|---|---|---|---|
| Dịch vụ xác thực chung Meta Lift | Bearer token | Token hợp lệ và phiên còn hiệu lực | Nguồn API contract; cách triển khai chưa được mô tả |
| Principal hiện hành | account ID | Có principal gắn với token | Tên claim/field chỉ là biến logic, không phải claim contract |
| Admin account profile | role | role phải là Admin | Contract API; DDL candidate dùng ADMIN |
| Authorization context | adminScope | GLOBAL hoặc SALES_MANAGER | Nguồn vật lý chưa được phê duyệt |
| Authorization context | managedSaleIds | GLOBAL nhận []; SALES_MANAGER nhận Sale được giao | Bội số và bảng quan hệ chưa được chốt |
| Authorization policy | permissions | Tập quyền hiệu lực do server tính | Catalog và persistence chưa được chốt |

### 0.3. Check kết quả

- Nếu token thiếu, trả 401 ML-AUTH-001.
- Nếu token sai, hết hạn hoặc bị thu hồi, trả 401 ML-AUTH-002.
- Nếu tài khoản bị vô hiệu hóa hoặc không còn phiên hợp lệ, trả 401 ML-AUTH-003.
- Nếu principal hợp lệ nhưng không có account profile tương ứng, từ chối 401 ML-AUTH-003 theo mặc định DERIVED; không dựng profile rỗng.
- Nếu role không phải Admin, trả 403 ML-AUTH-004.
- Nếu scope hoặc authorization context không thể được xác định hợp lệ, từ chối theo nguyên tắc fail-closed bằng 403 ML-AUTH-004; đây là mặc định DERIVED, cần xác nhận.
- Mỗi lỗi được ánh xạ tại [06_Error.md](./06_Error.md).

## 1. Validate data input

### 1.1. Check request header

- Method phải là GET; method khác trả ML-REQ-010.
- Accept phải cho phép application/json; nếu không hỗ trợ trả ML-REQ-011.

### 1.2. Check request shape

- Endpoint không khai báo path parameter.
- Endpoint không khai báo query parameter; query không hỗ trợ trả ML-REQ-004.
- Endpoint không nhận body.
- Không yêu cầu Content-Type hoặc Idempotency-Key.

## 2. Get thông tin

### 2.1. Query

| Target table | Column get | Chú thích | Remarks |
|---|---|---|---|
| metalift.user_accounts AS ua | ua.id | ID tài khoản từ principal | DDL candidate; chưa áp dụng |
| ↑ | ua.display_name | Tên hiển thị Admin | DDL candidate; chưa áp dụng |
| ↑ | ua.role | Vai trò tài khoản | DDL candidate; role ADMIN map sang Admin |
| Admin authorization context (logical) | adminScope | Phạm vi Admin | Chưa có bảng/cột vật lý được duyệt |
| ↑ | managedSaleIds | Sale được giao | Chưa có quan hệ vật lý được duyệt |
| Authorization policy context (logical) | permissions | Quyền hiệu lực | Chưa có catalog/cột vật lý được duyệt |

### 2.2. JOIN

| Target table | Join condition | Join type |
|---|---|---|
| metalift.user_accounts AS ua (candidate) | ua.id = principal.accountId | BASE lookup; accountId là biến logic từ dịch vụ xác thực |
| Authorization context | Chưa xác định | N/A — không suy ra JOIN vật lý |

### 2.3. WHERE

- ua.id = principal.accountId.
- Authentication context phải còn hiệu lực theo dịch vụ xác thực chung.
- ua.role = ADMIN theo DDL candidate; wire role trả về là Admin.
- Không lọc theo Sale ngoài danh sách được gán cho SALES_MANAGER; AD01 chỉ trả chính sách/phạm vi của caller.

### 2.4. ORDER BY

- N/A — truy vấn một account và ngữ cảnh quyền hiện hành.

### 2.5. Trình tự đọc

~~~text
1. Xác thực Bearer token và lấy principal hiện hành.
2. Đọc account profile theo principal ID.
3. Từ chối nếu không tìm thấy profile còn hiệu lực hoặc role không phải Admin.
4. Phân giải adminScope, managedSaleIds và effective permissions từ authorization context.
5. Từ chối nếu scope không hợp lệ; không mặc định nâng scope thành GLOBAL.
6. Map dữ liệu thành AdminSession.
~~~

Truy vấn SQL ở dưới chỉ là biểu diễn của DDL ứng viên, không phải bằng chứng truy vấn runtime:

~~~sql
SELECT ua.id, ua.display_name, ua.role
FROM metalift.user_accounts AS ua
WHERE ua.id = :principal_account_id;
~~~

DDL candidate không có cột active status, adminScope, managedSaleIds hoặc permissions. Trạng thái phiên thuộc bước xác thực; ba trường quyền thuộc authorization context logic chưa có nguồn vật lý được duyệt.

## 3. Insert/Update thông tin

### 3.1. Target table

- N/A — READ-ONLY API.

### 3.2. Conditions

- Không có điều kiện ghi dữ liệu.

### 3.3. Items update/insert

- Không có mutation; xem [07_table.md](./07_table.md).

### 3.4. Parameters

- N/A — READ-ONLY API.

## 4. Check kết quả execute query

### 4.1. Thành công

- HTTPStatus = 200.
- businessCode = ML-COM-000.
- Map từng response field theo [04_Response.md](./04_Response.md).
- data chứa AdminSession; meta là {}; errors là [].
- traceId dùng X-Trace-Id đã nhận hoặc mã do server tạo.

### 4.2. Lỗi hệ thống

- Dịch vụ xác thực/phân quyền tạm không sẵn sàng có thể trả 503 ML-SYS-002.
- Dịch vụ phụ thuộc trả lỗi hoặc response không hợp lệ có thể trả 502 ML-SYS-003.
- Dịch vụ phụ thuộc timeout có thể trả 504 ML-SYS-004.
- Lỗi nội bộ không phân loại được trả 500 ML-SYS-001.
- errors[].field = tên field/path bị lỗi; dùng null nếu lỗi không gắn với field.
- errors[].code = business code của nhánh lỗi trong [06_Error.md](./06_Error.md).
- errors[].message = thông báo tiếng Việt ngắn gọn theo envelope dùng chung.
- errors[].rejectedValue = chỉ trả nếu an toàn; bỏ qua nếu không có hoặc chứa dữ liệu nhạy cảm.
- Không trả stack trace, SQL hoặc bí mật trong message.

### 4.3. Validate lỗi

- Lỗi xác thực, quyền, method và Accept được ánh xạ theo [06_Error.md](./06_Error.md).
- API không có validation cho path hoặc body field vì không khai báo path/body.

### 4.4. Map response

- data.adminId = ua.id, chuyển thành opaque string.
- data.displayName = ua.display_name.
- data.role = Admin khi ua.role = ADMIN.
- data.adminScope = authorizationContext.adminScope.
- data.managedSaleIds = [] khi adminScope = GLOBAL.
- data.managedSaleIds = danh sách Sale được gán khi adminScope = SALES_MANAGER.
- data.permissions = danh sách quyền hiệu lực do server tính.
- permissions chỉ hỗ trợ UI; không dùng để cấp quyền API ở client.
