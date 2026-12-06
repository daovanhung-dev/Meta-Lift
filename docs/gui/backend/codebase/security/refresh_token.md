## Danh mục element

| STT | Tên element | Phân loại | Phạm vi | Nhiệm vụ chính |
| --- | --- | --- | --- | --- |
| 01 | `generate_refresh_token` | Function | Public; token factory | Sinh refresh token ngẫu nhiên bằng nguồn ngẫu nhiên mật mã. |
| 02 | `hash_refresh_token` | Function | Public | Tạo digest có khóa từ token để lớp nghiệp vụ sử dụng khi lưu và đối chiếu. |
| 03 | `compare_refresh_token` | Function | Public | So sánh digest refresh token bằng primitive chống rò rỉ timing khi so sánh, thay vì phép bằng chuỗi thông thường. |
| 04 | `_get_refresh_token_pepper` | Function | Internal | Cung cấp khóa HMAC từ cấu hình, không sử dụng khóa rỗng. |
| 05 | `_secret_value` | Function | Internal | Chuẩn hóa giá trị cấu hình pepper thành chuỗi. |

Module định nghĩa 5 function đồng bộ; không định nghĩa class riêng, hằng số hay đối tượng trạng thái cấp module. Module tạo opaque token, tính HMAC-SHA256 và so sánh digest; không lưu token, không thực hiện rotation, expiry hoặc thu hồi token.

## Đặc tả chi tiết từng element

### `generate_refresh_token`

| Trường đặc tả | Nội dung |
| --- | --- |
| 1. Tên element | `generate_refresh_token` |
| 2. Phân loại | Function — Public; token factory, đồng bộ. |
| 3. Đầu vào | Không có tham số. |
| 4. Đầu ra | `str` — chuỗi opaque URL-safe từ 48 byte ngẫu nhiên (64 ký tự base64url không padding). |
| 5. Logic | 1. Gọi `secrets.token_urlsafe(48)`. 2. Trả trực tiếp chuỗi token; không tạo JWT, không gắn user ID, thời hạn hoặc metadata vào token. |
| 6. Các thuộc tính | Không có trạng thái hoặc biến cục bộ riêng. |
| 7. Các phương thức | Không áp dụng. |
| 8. Nhiệm vụ của hàm | Sinh refresh token ngẫu nhiên bằng nguồn ngẫu nhiên mật mã. |

### `hash_refresh_token`

| Trường đặc tả | Nội dung |
| --- | --- |
| 1. Tên element | `hash_refresh_token` |
| 2. Phân loại | Function — Public, đồng bộ. |
| 3. Đầu vào | `token: str` — refresh token gốc. Phụ thuộc cấu hình pepper. |
| 4. Đầu ra | `str \| JSONResponse` — digest HMAC-SHA256 dạng hex 64 ký tự hoặc lỗi mặc định khi thiếu pepper. |
| 5. Logic | 1. Gọi `_get_refresh_token_pepper()`. 2. Nếu pepper là `JSONResponse`, trả trực tiếp response. 3. Mã hóa pepper và token thành bytes UTF-8. 4. Tạo HMAC bằng `hmac.new(pepper.encode("utf-8"), token.encode("utf-8"), hashlib.sha256)`. 5. Gọi `.hexdigest()` và trả kết quả. Không kiểm tra định dạng hoặc độ dài token; không bắt lỗi mã hóa hoặc lỗi HMAC. |
| 6. Các thuộc tính | `pepper: str \| JSONResponse`; đối tượng HMAC tạm thời. |
| 7. Các phương thức | Không áp dụng. |
| 8. Nhiệm vụ của hàm | Tạo digest có khóa từ token để lớp nghiệp vụ sử dụng khi lưu và đối chiếu. |

### `compare_refresh_token`

| Trường đặc tả | Nội dung |
| --- | --- |
| 1. Tên element | `compare_refresh_token` |
| 2. Phân loại | Function — Public, đồng bộ. |
| 3. Đầu vào | `token: str` — token nhận được; `stored_hash: str` — digest đã lưu. |
| 4. Đầu ra | `bool \| JSONResponse` — True nếu digest khớp, False nếu không khớp, hoặc response lỗi từ hash helper. |
| 5. Logic | 1. Gọi `hash_refresh_token(token)` và gán `token_hash`. 2. Nếu `token_hash` là JSONResponse, trả trực tiếp. 3. Gọi `hmac.compare_digest(token_hash, stored_hash)` và trả bool. 4. Không chuẩn hóa chữ hoa/thường, không kiểm tra riêng định dạng stored_hash. Ngoại lệ kiểu hoặc ký tự không ASCII của compare_digest không được bắt. |
| 6. Các thuộc tính | `token_hash: str \| JSONResponse`. |
| 7. Các phương thức | Không áp dụng. |
| 8. Nhiệm vụ của hàm | So sánh digest refresh token bằng primitive chống rò rỉ timing khi so sánh, thay vì phép bằng chuỗi thông thường. |

### `_get_refresh_token_pepper`

| Trường đặc tả | Nội dung |
| --- | --- |
| 1. Tên element | `_get_refresh_token_pepper` |
| 2. Phân loại | Function — Internal, đồng bộ. |
| 3. Đầu vào | Không có tham số. Đọc `settings.refresh_token_pepper`. |
| 4. Đầu ra | `str \| JSONResponse` — pepper dạng chuỗi hoặc response lỗi mặc định HTTP 500. |
| 5. Logic | 1. Gọi `get_settings()`. 2. Gọi `_secret_value(settings.refresh_token_pepper)` để lấy pepper. 3. Nếu `not pepper`, trả `error_response()`. 4. Nếu pepper truthy, trả pepper. Không tự tạo pepper, không trim hoặc kiểm tra độ dài trong helper. |
| 6. Các thuộc tính | `settings`, `pepper: str \| None`. |
| 7. Các phương thức | Không áp dụng. |
| 8. Nhiệm vụ của hàm | Cung cấp khóa HMAC từ cấu hình, không sử dụng khóa rỗng. |

### `_secret_value`

| Trường đặc tả | Nội dung |
| --- | --- |
| 1. Tên element | `_secret_value` |
| 2. Phân loại | Function — Internal, đồng bộ. |
| 3. Đầu vào | `value: Any` — giá trị cấu hình bí mật. |
| 4. Đầu ra | `str \| None`. |
| 5. Logic | 1. Nếu `value is None`, trả None. 2. Nếu `hasattr(value, "get_secret_value")`, gọi phương thức đó; trả None nếu kết quả None, ngược lại trả `str(secret_value)`. 3. Với đối tượng khác, trả `str(value)`. Không xác thực nội dung hoặc loại bỏ khoảng trắng. |
| 6. Các thuộc tính | `secret_value` trong nhánh mở bí mật. |
| 7. Các phương thức | Không áp dụng. |
| 8. Nhiệm vụ của hàm | Chuẩn hóa giá trị cấu hình pepper thành chuỗi. |

## Hợp đồng dữ liệu refresh token

| Thành phần | Định dạng / trách nhiệm |
| --- | --- |
| Token gốc | Opaque URL-safe từ 48 byte ngẫu nhiên; không chứa claim. |
| Pepper | Chuỗi bí mật lấy từ Settings; mã hóa UTF-8 làm khóa HMAC. |
| Digest | HMAC-SHA256 trên token UTF-8, biểu diễn hex chữ thường 64 ký tự. |
| So sánh | Đối chiếu digest tính lại với stored_hash bằng compare_digest. |
| Lưu trữ và vòng đời | Caller chịu trách nhiệm lưu digest, xác định hết hạn, thu hồi, rotation và liên kết với người dùng; module không triển khai các thao tác này. |

## Đối tượng phụ thuộc và hợp đồng sử dụng

| Đối tượng | Phân loại | Thuộc tính/phương thức sử dụng | Vai trò |
| --- | --- | --- | --- |
| `secrets` | Module — Python | `token_urlsafe(48)` | Sinh token ngẫu nhiên URL-safe. |
| `hmac` | Module — Python | `new()`, `compare_digest()` | Tính HMAC và đối chiếu digest. |
| `hashlib` | Module — Python | `sha256` | Thuật toán digest cho HMAC. |
| `HMAC` | Class — Python hmac | `hexdigest()` | Chuyển digest thành chuỗi hex. |
| `get_settings` | Function — config | `get_settings()` | Lấy cấu hình mặc định. |
| `Settings` | Class — config | `refresh_token_pepper` | Cung cấp pepper bí mật. |
| `JSONResponse` | Class — Starlette | `isinstance(...)` | Nhận diện lỗi cấu hình. |
| `error_response` | Function — responses | `error_response()` | Tạo response lỗi mặc định. |

## Quan hệ phụ thuộc và vòng đời

| Luồng | Thứ tự thực thi |
| --- | --- |
| Phát hành | `generate_refresh_token()` → token gốc; `hash_refresh_token(token)` → digest hoặc lỗi. Caller chịu trách nhiệm cấp token và lưu digest. |
| Tính digest | `hash_refresh_token()` → `_get_refresh_token_pepper()` → `_secret_value()` → HMAC-SHA256 → hex. |
| Đối chiếu | `compare_refresh_token()` → `hash_refresh_token()` → `hmac.compare_digest()` → bool hoặc response lỗi. |
| Thiếu pepper | `_get_refresh_token_pepper()` → `error_response()` → trả lỗi xuyên qua hash và compare. |

## Nguồn mã tham chiếu

- Source: [`refresh_token.py`](https://github.com/daovanhung-dev/Study2Work/blob/22921db1d0e0a3e8cd4f40212c13c0fcef8434ba/apps/study-server/app/core/security/refresh_token.py).
- Commit: `22921db1d0e0a3e8cd4f40212c13c0fcef8434ba`.
- Blob SHA: `0c9ee644eec5dc2e5746be978a5ad00a73ab11a8`.
