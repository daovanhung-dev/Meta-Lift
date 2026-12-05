# META LIFT — Chuẩn Response toàn dự án

**DocID:** ML-CORE-RESPONSE-01 · **Phiên bản:** 1.0  
**Phạm vi:** Tất cả API HTTP của Meta Lift  
**Business code:** [`business_codes.md`](business_codes.md) · **Chuẩn Request:** [`requests.md`](requests.md)

## 1. Quy tắc chung

Mọi response HTTP có body dùng cùng một envelope. Client dựa trên HTTP status và `businessCode` để xử lý; không phân tích nội dung `message` để rẽ nhánh nghiệp vụ. `message` là tiếng Việt, thân thiện với người dùng và có thể thay đổi câu chữ mà không làm đổi hợp đồng.

API tải lên/truy cập tệp vẫn trả envelope JSON với media reference và metadata hoặc quyền truy cập ngắn hạn. API không nhúng byte tệp vào `data`; việc truyền byte qua kênh media riêng là data transfer, không phải response nghiệp vụ API.

| Trường | Kiểu | Bắt buộc | Ý nghĩa |
|---|---|---:|---|
| `success` | `boolean` | Có | `true` khi API xử lý thành công; `false` khi request không thể hoàn tất theo quy tắc API. |
| `businessCode` | `string` | Có | Mã ổn định dạng `ML-<DOMAIN>-NNN`, được tra trong [`business_codes.md`](business_codes.md). |
| `message` | `string` | Có | Thông báo tiếng Việt ngắn gọn; không chứa stack trace, SQL hoặc bí mật. |
| `data` | `object | array | null` | Có | Dữ liệu trả về khi thành công; bằng `null` trong lỗi. |
| `meta` | `object` | Có | Metadata; `{}` nếu không có metadata bổ sung. Danh sách dùng `meta.pagination`. |
| `traceId` | `string` | Có | Mã tương quan do server tiếp nhận hoặc tạo; đồng thời trả trong header `X-Trace-Id`. |
| `errors` | `array` | Có | Mảng rỗng khi thành công; một hoặc nhiều chi tiết lỗi khi thất bại. |

Mỗi phần tử `errors` có cấu trúc:

| Trường | Kiểu | Ý nghĩa |
|---|---|---|
| `field` | `string | null` | Tên JSON path hoặc tham số bị lỗi; `null` nếu lỗi không gắn với một trường cụ thể. |
| `code` | `string` | Business code cụ thể của lỗi trường; luôn có trong danh mục. |
| `message` | `string` | Giải thích ngắn gọn lỗi tại trường đó. |
| `rejectedValue` | `any` (tùy chọn) | Giá trị bị từ chối nếu an toàn để trả; phải bỏ hoặc che dữ liệu nhạy cảm. |

`meta.pagination` khi response là danh sách:

| Trường | Kiểu | Ý nghĩa |
|---|---|---|
| `page` | `integer` | Trang hiện tại, bắt đầu từ 1. |
| `pageSize` | `integer` | Số phần tử tối đa trên trang. |
| `total` | `integer` | Tổng số bản ghi khớp bộ lọc. |
| `totalPages` | `integer` | Tổng số trang; bằng 0 khi không có bản ghi. |

## 2. HTTP status và loại response

| HTTP status | `success` | Dùng cho | Quy tắc `data` |
|---:|---:|---|---|
| `200 OK` | `true` | Đọc dữ liệu, cập nhật hoàn tất, ra quyết định nghiệp vụ hợp lệ, danh sách rỗng, thao tác không cần tạo resource mới. Mã thường là `ML-COM-000` hoặc mã kết quả domain. | Resource hoặc danh sách trong `data`; thao tác không trả resource dùng `null`. |
| `201 Created` | `true` | Tạo resource đồng bộ như phân công, chỉ thị hoặc lịch mới. Mã thường là `ML-COM-001` hoặc mã kết quả domain. | Resource vừa tạo trong `data`; có thể trả header `Location`. |
| `202 Accepted` | `true` | Đã nhận yêu cầu xử lý nền như phân tích AI hoặc tác vụ media; `ML-COM-002`. | Trả `operationId` và trạng thái ban đầu trong `data`. Chưa khẳng định tác vụ đã hoàn tất. |
| `400 Bad Request` | `false` | JSON hỏng, query/path sai cú pháp, thiếu header bắt buộc hoặc idempotency key không hợp lệ; `ML-REQ-001/004/009`. | `null`; có thể có lỗi trường trong `errors`. |
| `401 Unauthorized` | `false` | Thiếu, hết hạn, sai hoặc bị thu hồi thông tin xác thực; `ML-AUTH-001/002/003`. | `null`. |
| `403 Forbidden` | `false` | Người dùng đã xác thực nhưng thiếu role/permission hoặc truy cập ngoài phạm vi dữ liệu; `ML-AUTH-004/005`. | `null`. |
| `404 Not Found` | `false` | Không tìm thấy endpoint hoặc resource trong phạm vi được phép nhìn thấy; `ML-RESOURCE-001`. | `null`. |
| `405 Method Not Allowed` | `false` | Endpoint tồn tại nhưng HTTP method không được hỗ trợ; `ML-REQ-010`. | `null`; có thể kèm header `Allow` liệt kê method hợp lệ. |
| `406 Not Acceptable` | `false` | Header `Accept` không có định dạng response endpoint hỗ trợ; `ML-REQ-011`. | `null`. |
| `408 Request Timeout` | `false` | Server đã nhận request nhưng hết thời gian chờ trước khi nhận đủ nội dung; `ML-REQ-012`. | `null`; client có thể cần gửi lại theo quy tắc retry của request. |
| `409 Conflict` | `false` | Trạng thái nghiệp vụ hiện tại không cho phép thao tác, trùng resource hoặc xung đột idempotency/concurrency; `ML-REQ-007`, `ML-RESOURCE-002/003/004` hoặc mã lỗi domain. | `null`; `errors` giải thích xung đột nếu có. |
| `413 Content Too Large` | `false` | Body hoặc tệp vượt giới hạn tiếp nhận của endpoint; `ML-REQ-006`. | `null`. |
| `415 Unsupported Media Type` | `false` | `Content-Type` không được endpoint hỗ trợ; `ML-REQ-005`. | `null`. |
| `422 Unprocessable Content` | `false` | Request đúng cú pháp nhưng không đạt validation hoặc quy tắc nghiệp vụ; `ML-REQ-002/003` hoặc mã lỗi domain. | `null`; trả từng lỗi trường trong `errors` khi xác định được. |
| `429 Too Many Requests` | `false` | Vượt giới hạn request; `ML-REQ-008`; có thể kèm `Retry-After`. | `null`. |
| `500 Internal Server Error` | `false` | Lỗi nội bộ không dự kiến; `ML-SYS-001`. | `null`; không lộ thông tin kỹ thuật nhạy cảm. |
| `502 Bad Gateway` | `false` | Dịch vụ phụ thuộc trả phản hồi lỗi hoặc không hợp lệ; `ML-SYS-003`. | `null`. |
| `503 Service Unavailable` | `false` | Dịch vụ Meta Lift hoặc dịch vụ phụ thuộc tạm thời không sẵn sàng; `ML-SYS-002`. | `null`; có thể kèm `Retry-After`. |
| `504 Gateway Timeout` | `false` | Dịch vụ phụ thuộc không phản hồi trong thời hạn; `ML-SYS-004`. | `null`. |

Meta Lift không dùng `204 No Content` cho API chuẩn: thao tác thành công không có resource vẫn trả envelope `200` với `data: null`. HTTP redirect không phải response nghiệp vụ API; client gọi URL canonical và server trả lỗi cấu hình nếu route không tồn tại.

Các lỗi ở lớp HTTP chỉ được trả envelope nếu request đã tới API gateway/application. Lỗi DNS, TLS hoặc đứt kết nối trước khi nhận response không có HTTP status hay JSON body để client xử lý.

Các quyết định hợp lệ như từ chối yêu cầu, yêu cầu bổ sung, hoặc từ chối duyệt GPS là kết quả nghiệp vụ thành công: trả HTTP `200`, `success: true`, business code kết quả và trạng thái mới trong `data`. Chỉ lỗi khiến thao tác không được ghi nhận mới trả `success: false`.

## 3. Ví dụ response thành công

### 3.1. Đọc một resource

```json
{
  "success": true,
  "businessCode": "ML-COM-000",
  "message": "Thành công.",
  "data": {
    "adminId": "usr_01J8K2",
    "displayName": "Nguyễn An",
    "role": "Admin"
  },
  "meta": {},
  "traceId": "tr_01J8K3",
  "errors": []
}
```

### 3.2. Danh sách có kết quả

```json
{
  "success": true,
  "businessCode": "ML-COM-000",
  "message": "Lấy danh sách thành công.",
  "data": [{"requestId": "cr_104", "status": "PENDING"}],
  "meta": {"pagination": {"page": 1, "pageSize": 20, "total": 1, "totalPages": 1}},
  "traceId": "tr_01J8K4",
  "errors": []
}
```

### 3.3. Danh sách rỗng

```json
{
  "success": true,
  "businessCode": "ML-COM-000",
  "message": "Không có bản ghi phù hợp.",
  "data": [],
  "meta": {"pagination": {"page": 1, "pageSize": 20, "total": 0, "totalPages": 0}},
  "traceId": "tr_01J8K5",
  "errors": []
}
```

### 3.4. Tạo resource

```json
{
  "success": true,
  "businessCode": "ML-COM-001",
  "message": "Đã tạo bản ghi.",
  "data": {"assignmentId": "as_203", "status": "ACTIVE"},
  "meta": {},
  "traceId": "tr_01J8K6",
  "errors": []
}
```

### 3.5. Tiếp nhận xử lý nền

```json
{
  "success": true,
  "businessCode": "ML-COM-002",
  "message": "Yêu cầu đã được tiếp nhận.",
  "data": {"operationId": "op_702", "status": "ACCEPTED"},
  "meta": {},
  "traceId": "tr_01J8K7",
  "errors": []
}
```

### 3.6. Cấp quyền truy cập media

```json
{
  "success": true,
  "businessCode": "ML-COM-000",
  "message": "Đã cấp quyền truy cập tệp.",
  "data": {
    "mediaRef": "media_901",
    "contentType": "image/jpeg",
    "sizeBytes": 428100,
    "downloadUrl": "https://media.metalift.example/access/opaque-token",
    "expiresAt": "2026-12-05T09:35:00+07:00"
  },
  "meta": {},
  "traceId": "tr_01J8K8",
  "errors": []
}
```

`downloadUrl` là URL riêng tư, thời hạn ngắn; client không ghi URL này vào log và xin quyền mới khi hết hạn. Byte tệp được truyền qua kênh media riêng, không dùng envelope JSON.

## 4. Ví dụ response lỗi

### 4.1. Sai JSON hoặc request format

```json
{
  "success": false,
  "businessCode": "ML-REQ-001",
  "message": "Request không đúng định dạng.",
  "data": null,
  "meta": {},
  "traceId": "tr_01J8K8",
  "errors": [{"field": null, "code": "ML-REQ-001", "message": "JSON body không phân tích được."}]
}
```

### 4.2. Validation nhiều trường

```json
{
  "success": false,
  "businessCode": "ML-REQ-003",
  "message": "Một hoặc nhiều trường không hợp lệ.",
  "data": null,
  "meta": {},
  "traceId": "tr_01J8K9",
  "errors": [
    {"field": "technicianId", "code": "ML-ASSIGN-102", "message": "Tài khoản được chọn không có vai trò Kỹ thuật."},
    {"field": "reason", "code": "ML-REQ-002", "message": "Trường này bắt buộc khi đổi kỹ thuật."}
  ]
}
```

### 4.3. Xác thực, quyền và resource

Response `401`, `403` và `404` dùng mã `ML-AUTH-001/002/003`, `ML-AUTH-004/005` và `ML-RESOURCE-001` tương ứng. Response luôn giữ envelope; không trả dữ liệu resource nếu người gọi không được phép nhìn thấy nó.

### 4.4. Xung đột trạng thái hoặc lặp lệnh

```json
{
  "success": false,
  "businessCode": "ML-RESOURCE-003",
  "message": "Bản ghi đã được xử lý trước đó.",
  "data": null,
  "meta": {},
  "traceId": "tr_01J8L0",
  "errors": [{"field": null, "code": "ML-RESOURCE-003", "message": "Trạng thái hiện tại không cho phép thao tác này."}]
}
```

### 4.5. Tệp, giới hạn tần suất và dịch vụ phụ thuộc

Tệp quá lớn trả `413`/`ML-REQ-006`; media type sai trả `415`/`ML-REQ-005`; vượt rate limit trả `429`/`ML-REQ-008`; lỗi phụ thuộc trả `502`/`ML-SYS-003`, `503`/`ML-SYS-002` hoặc `504`/`ML-SYS-004`. Response có thể kèm `Retry-After` nhưng vẫn dùng cùng envelope.

### 4.6. Lỗi nội bộ

```json
{
  "success": false,
  "businessCode": "ML-SYS-001",
  "message": "Hệ thống chưa thể xử lý yêu cầu.",
  "data": null,
  "meta": {},
  "traceId": "tr_01J8L1",
  "errors": []
}
```

## 5. Quy tắc client

- Kiểm tra HTTP status và `success`; dùng `businessCode` để quyết định hành vi cụ thể.
- Dùng `traceId` khi báo lỗi cho bộ phận vận hành; không gửi thông tin đăng nhập trong log.
- Chỉ retry lỗi tạm thời hoặc response `202` theo quy tắc của endpoint; không tự retry quyết định nghiệp vụ `409`/`422`.
- Danh sách rỗng là thành công, không phải lỗi `404`.
- Mọi mã trong response phải tồn tại tại [`business_codes.md`](business_codes.md).
