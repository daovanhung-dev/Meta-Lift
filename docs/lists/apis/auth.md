# API xác thực chung — AU01

## POST /api/v1/auth/login

Endpoint công khai cấp access token và refresh token cho ADMIN, SALE, TECHNICIAN và CUSTOMER.
Sử dụng [chuẩn request](../core/requests.md), [response](../core/responses.md) và [business code](../core/business_codes.md).

Request JSON

```json
{"identifier": "admin", "password": "<password>"}
```

- `identifier` là username (không phân biệt chữ hoa/thường, bắt đầu bằng chữ cái ASCII, tối đa 100 ký tự, cho phép chữ, số, dấu chấm, gạch dưới và gạch ngang) hoặc số điện thoại chuẩn E.164. Số Việt Nam dạng 10 chữ số bắt đầu bằng 0 được chuyển thành +84. Loại bỏ khoảng trắng ở hai đầu định danh.
- `password` là chuỗi từ 1 đến 1024 ký tự, giữ nguyên khi xác minh Argon2id.
- Endpoint được miễn Authorization và Idempotency-Key.

Response 200 theo envelope, với `businessCode=ML-COM-000` và `data` có cấu trúc

```json
{
  "accessToken": "<jwt>",
  "refreshToken": "<opaque-token>",
  "tokenType": "Bearer",
  "expiresIn": 900,
  "refreshExpiresIn": 2592000,
  "user": {
    "id": "550e8400-e29b-41d4-a716-446655440000",
    "displayName": "Quản trị viên",
    "role": "ADMIN"
  }
}
```

JWT chứa sub (ID tài khoản), role, jti, iss, aud, iat, exp. Access token có hạn mặc định 15 phút. Refresh token opaque có hạn trượt mặc định 30 ngày. Thời hạn lấy từ Settings. Response đăng nhập có Cache-Control: no-store.

| HTTP | Code | Điều kiện |
|---|---|---|
| 400 | ML-REQ-001 | JSON sai cú pháp |
| 422 | ML-REQ-002/003 | Thiếu trường hoặc trường không hợp lệ |
| 401 | ML-AUTH-006 | Sai thông tin đăng nhập, tài khoản không tồn tại hoặc không hoạt động |
| 429 | ML-REQ-008 | Đã có 5 lần thất bại trong cửa sổ 15 phút theo tài khoản/định danh hoặc IP |
| 503 | ML-SYS-002 | Kết nối database không khả dụng |
| 500 | ML-SYS-001 | Lỗi hệ thống |

Bộ đếm lưu trong PostgreSQL. Username và phone cùng tài khoản dùng chung bộ đếm. Đăng nhập thành công xóa bộ đếm tài khoản. Bộ đếm IP giữ đến hết cửa sổ để ngăn né giới hạn bằng một tài khoản khác đã biết mật khẩu. IP lấy từ kết nối mà ứng dụng nhận được. Response 429 có Retry-After tính bằng giây.

Sau khi xác thực thành công, cập nhật last_login_at trong cùng transaction. Tài khoản cũ được giữ lại và mặc định chưa có thông tin đăng nhập. CLI tạo tài khoản hoạt động với mật khẩu băm Argon2id.

## POST /api/v1/auth/refresh

Endpoint công khai nhận refresh token đang còn hiệu lực, xoay token và trả cặp token mới. Request không nhận Authorization hoặc Idempotency-Key.

Request JSON

```json
{"refreshToken": "<opaque-token>"}
```

Response 200 theo envelope, với `businessCode=ML-COM-000` và `data`:

```json
{
  "accessToken": "<jwt>",
  "refreshToken": "<new-opaque-token>",
  "tokenType": "Bearer",
  "expiresIn": 900,
  "refreshExpiresIn": 2592000
}
```

Refresh token được lưu phía server dưới dạng HMAC-SHA256 digest bằng pepper cấu hình. Khi refresh thành công, token cũ được đánh dấu đã dùng, token mới thuộc cùng phiên thiết bị và hạn phiên trượt thêm 30 ngày. Nhiều phiên thiết bị độc lập được hỗ trợ. Nếu một token đã dùng bị gửi lại, backend thu hồi toàn bộ token trong phiên thiết bị đó.

| HTTP | Code | Điều kiện |
|---|---|---|
| 400 | ML-REQ-001 | JSON sai cú pháp |
| 422 | ML-REQ-002/003 | Thiếu refreshToken hoặc trường không hợp lệ |
| 401 | ML-AUTH-002 | Refresh token không tồn tại, hết hạn, đã thu hồi hoặc bị replay |
| 401 | ML-AUTH-003 | Tài khoản bị vô hiệu hóa |
| 503 | ML-SYS-002 | Kết nối database không khả dụng |
| 500 | ML-SYS-001 | Lỗi hệ thống |

Response refresh có `Cache-Control: no-store`. Backend không ghi token thô vào database hoặc log.
