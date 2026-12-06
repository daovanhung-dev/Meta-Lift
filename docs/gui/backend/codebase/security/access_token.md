## Danh mục element

| STT | Tên element | Phân loại | Phạm vi | Nhiệm vụ chính |
| --- | --- | --- | --- | --- |
| 01 | `create_access_token` | Function | Public; token factory | Tạo JWT access token theo cấu hình thời hạn, issuer, audience và thuật toán ký. |
| 02 | `decode_access_token` | Function | Public; token verifier | Giải mã và xác minh JWT access token theo khóa, thuật toán và claim bắt buộc. |
| 03 | `_add_custom_claims` | Function | Internal | Bổ sung claim tùy chỉnh nhưng giữ nguyên các claim dành riêng. |
| 04 | `_get_signing_key` | Function | Internal | Cung cấp khóa ký tương ứng với thuật toán đang cấu hình. |
| 05 | `_get_verification_key` | Function | Internal | Cung cấp khóa xác minh chữ ký JWT. |
| 06 | `_secret_value` | Function | Internal | Chuẩn hóa giá trị cấu hình bí mật cho thư viện JWT. |
| 07 | `_invalid_access_token` | Function | Internal | Chuẩn hóa phản hồi lỗi xác thực access token. |
| 08 | `ACCESS_TOKEN_TYPE` | Constant (str) | Public | Định danh JWT access token. |
| 09 | `RESERVED_CLAIMS` | Constant (set[str]) | Public | Ngăn custom claims ghi đè các claim dành riêng. |

Module định nghĩa 7 function đồng bộ và 2 hằng số cấp module; không định nghĩa class riêng. Module tạo và xác minh JWT access token; không truy vấn database, không quản lý phiên hoặc thu hồi token.

## Đặc tả chi tiết từng element

### `create_access_token`

| Trường đặc tả | Nội dung |
| --- | --- |
| 1. Tên element | `create_access_token` |
| 2. Phân loại | Function — Public; token factory, đồng bộ. |
| 3. Đầu vào | Các tham số keyword-only: `user_id: str` — định danh người dùng; `roles: list[str] \| None = None` — danh sách role; `claims: Mapping[str, Any] \| None = None` — claim bổ sung. Phụ thuộc Settings JWT. |
| 4. Đầu ra | `str \| JSONResponse` — JWT đã ký hoặc response lỗi mặc định khi thiếu khóa ký. |
| 5. Logic | 1. Lấy `settings = get_settings()` và `now = datetime.now(UTC)`. 2. Tạo payload gồm `sub=user_id`, `type=ACCESS_TOKEN_TYPE`, `roles=roles or []`, `jti=str(uuid4())`, `iat=now`, `exp=now + timedelta(minutes=settings.jwt_access_token_expire_minutes)`, `iss=settings.jwt_issuer`, `aud=settings.jwt_audience`. 3. Gọi `_add_custom_claims(payload=payload, claims=claims)` để cập nhật payload, bỏ qua các claim dành riêng. 4. Gọi `_get_signing_key()`; nếu nhận `JSONResponse` thì trả trực tiếp response đó. 5. Gọi `jwt.encode(payload, signing_key, algorithm=settings.jwt_algorithm)` và trả token. Không bắt ngoại lệ từ `jwt.encode` hoặc tự xác minh dữ liệu đầu vào. |
| 6. Các thuộc tính | `settings`, `now`, `payload: dict[str, Any]`, `signing_key`; không có cache hoặc trạng thái riêng. |
| 7. Các phương thức | Không áp dụng. |
| 8. Nhiệm vụ của hàm | Tạo JWT access token theo cấu hình thời hạn, issuer, audience và thuật toán ký. |

### `decode_access_token`

| Trường đặc tả | Nội dung |
| --- | --- |
| 1. Tên element | `decode_access_token` |
| 2. Phân loại | Function — Public; token verifier, đồng bộ. |
| 3. Đầu vào | `token: str` — chuỗi JWT cần xác minh. Phụ thuộc Settings JWT. |
| 4. Đầu ra | `dict[str, Any] \| JSONResponse` — payload được xác minh hoặc lỗi xác thực HTTP 401; lỗi thiếu khóa xác minh trả response mặc định HTTP 500. |
| 5. Logic | 1. Lấy Settings và gọi `_get_verification_key()`. Nếu kết quả là `JSONResponse`, trả trực tiếp. 2. Nếu `not token.isascii()`, trả `_invalid_access_token()`. 3. Trong `try`, gọi `jwt.decode(token, verification_key, algorithms=[settings.jwt_algorithm], issuer=settings.jwt_issuer, audience=settings.jwt_audience, options={"require": ["sub", "type", "jti", "iat", "exp", "iss", "aud"]})`. PyJWT thực hiện kiểm tra chữ ký và claim theo cấu hình. 4. Nếu phát sinh `PyJWTError` trong bước decode, trả `_invalid_access_token()`. 5. Kiểm tra `payload.get("type") == ACCESS_TOKEN_TYPE`; nếu sai, trả lỗi. 6. Lấy `user_id = payload.get("sub")`; nếu không phải `str` hoặc rỗng, trả lỗi. 7. Trả payload. Không xác minh role, sự tồn tại người dùng, trạng thái tài khoản hoặc việc thu hồi JWT tại module này. |
| 6. Các thuộc tính | `settings`, `verification_key`, `payload`, `user_id`; không có trạng thái riêng. |
| 7. Các phương thức | Không áp dụng. |
| 8. Nhiệm vụ của hàm | Giải mã và xác minh JWT access token theo khóa, thuật toán và claim bắt buộc. |

### `_add_custom_claims`

| Trường đặc tả | Nội dung |
| --- | --- |
| 1. Tên element | `_add_custom_claims` |
| 2. Phân loại | Function — Internal, đồng bộ. |
| 3. Đầu vào | Keyword-only: `payload: dict[str, Any]` — payload đích; `claims: Mapping[str, Any] \| None` — dữ liệu bổ sung. |
| 4. Đầu ra | `None`; thay đổi trực tiếp dictionary `payload`. |
| 5. Logic | 1. Nếu `not claims`, kết thúc hàm. 2. Duyệt `claims.items()`. 3. Với mỗi `key, value`, nếu `key not in RESERVED_CLAIMS`, gán `payload[key] = value`; nếu thuộc tập dành riêng, bỏ qua. 4. Không sao chép sâu giá trị, không kiểm tra kiểu hoặc schema của custom claims. `roles` không nằm trong tập dành riêng và có thể bị ghi đè. |
| 6. Các thuộc tính | Biến lặp `key`, `value`; sử dụng `RESERVED_CLAIMS` cấp module. |
| 7. Các phương thức | Không áp dụng. |
| 8. Nhiệm vụ của hàm | Bổ sung claim tùy chỉnh nhưng giữ nguyên các claim dành riêng. |

### `_get_signing_key`

| Trường đặc tả | Nội dung |
| --- | --- |
| 1. Tên element | `_get_signing_key` |
| 2. Phân loại | Function — Internal, đồng bộ. |
| 3. Đầu vào | Không có tham số. Đọc `jwt_algorithm`, `jwt_private_key`, `jwt_secret_key` từ Settings. |
| 4. Đầu ra | `str \| JSONResponse` — private key cho ES256, secret key cho nhánh còn lại hoặc response lỗi mặc định. |
| 5. Logic | 1. Gọi `get_settings()`. 2. Nếu `jwt_algorithm == "ES256"`, lấy `_secret_value(settings.jwt_private_key)`; nếu falsy trả `error_response()`, nếu có trả private key. 3. Với thuật toán khác, lấy `_secret_value(settings.jwt_secret_key)`; nếu falsy trả `error_response()`, nếu có trả secret key. 4. Không kiểm tra cấu trúc PEM hoặc độ dài khóa trong hàm. |
| 6. Các thuộc tính | `settings`, `private_key`, `secret_key` theo nhánh. |
| 7. Các phương thức | Không áp dụng. |
| 8. Nhiệm vụ của hàm | Cung cấp khóa ký tương ứng với thuật toán đang cấu hình. |

### `_get_verification_key`

| Trường đặc tả | Nội dung |
| --- | --- |
| 1. Tên element | `_get_verification_key` |
| 2. Phân loại | Function — Internal, đồng bộ. |
| 3. Đầu vào | Không có tham số. Đọc `jwt_algorithm`, `jwt_public_key`, `jwt_secret_key` từ Settings. |
| 4. Đầu ra | `str \| JSONResponse` — public key cho ES256, secret key cho nhánh còn lại hoặc response lỗi mặc định. |
| 5. Logic | 1. Gọi `get_settings()`. 2. Nếu `jwt_algorithm == "ES256"`, lấy `_secret_value(settings.jwt_public_key)`; nếu falsy trả `error_response()`, nếu có trả public key. 3. Với thuật toán khác, lấy `_secret_value(settings.jwt_secret_key)`; nếu falsy trả `error_response()`, nếu có trả secret key. 4. Không kiểm tra cấu trúc khóa tại hàm này. |
| 6. Các thuộc tính | `settings`, `public_key`, `secret_key` theo nhánh. |
| 7. Các phương thức | Không áp dụng. |
| 8. Nhiệm vụ của hàm | Cung cấp khóa xác minh chữ ký JWT. |

### `_secret_value`

| Trường đặc tả | Nội dung |
| --- | --- |
| 1. Tên element | `_secret_value` |
| 2. Phân loại | Function — Internal, đồng bộ. |
| 3. Đầu vào | `value: Any` — giá trị cấu hình bí mật hoặc đối tượng có phương thức `get_secret_value`. |
| 4. Đầu ra | `str \| None` — giá trị đã chuyển thành chuỗi hoặc `None`. |
| 5. Logic | 1. Nếu `value is None`, trả `None`. 2. Nếu `hasattr(value, "get_secret_value")`, gọi `value.get_secret_value()`. Nếu kết quả là `None`, trả `None`; ngược lại trả `str(secret_value)`. 3. Nếu không có thuộc tính trên, trả `str(value)`. Không trim hoặc xác thực nội dung. |
| 6. Các thuộc tính | Biến cục bộ `secret_value` trong nhánh mở bí mật. |
| 7. Các phương thức | Không áp dụng. |
| 8. Nhiệm vụ của hàm | Chuẩn hóa giá trị cấu hình bí mật cho thư viện JWT. |

### `_invalid_access_token`

| Trường đặc tả | Nội dung |
| --- | --- |
| 1. Tên element | `_invalid_access_token` |
| 2. Phân loại | Function — Internal, đồng bộ. |
| 3. Đầu vào | Không có tham số. |
| 4. Đầu ra | `JSONResponse` — HTTP 401, `DESIGN_AUTHENTICATION_REQUIRED`. |
| 5. Logic | 1. Gọi `error_response(status_code=401, business_code="DESIGN_AUTHENTICATION_REQUIRED", message="Token không hợp lệ hoặc đã hết hạn.")`. 2. Trả trực tiếp JSONResponse; trace ID do `error_response` giải quyết. |
| 6. Các thuộc tính | Không có trạng thái hoặc biến cục bộ riêng. |
| 7. Các phương thức | Không áp dụng. |
| 8. Nhiệm vụ của hàm | Chuẩn hóa phản hồi lỗi xác thực access token. |

### `ACCESS_TOKEN_TYPE`

| Trường đặc tả | Nội dung |
| --- | --- |
| 1. Tên element | `ACCESS_TOKEN_TYPE` |
| 2. Phân loại | Constant (str) — Public. |
| 3. Đầu vào | Không có. |
| 4. Đầu ra | `"access"`. |
| 5. Logic | Được gán tại thời điểm import, dùng khi tạo và kiểm tra claim `type`. |
| 6. Các thuộc tính | Giá trị `str` cố định theo quy ước. |
| 7. Các phương thức | Không áp dụng (không định nghĩa class trong module). |
| 8. Nhiệm vụ | Định danh JWT access token. |

### `RESERVED_CLAIMS`

| Trường đặc tả | Nội dung |
| --- | --- |
| 1. Tên element | `RESERVED_CLAIMS` |
| 2. Phân loại | Constant (set[str]) — Public. |
| 3. Đầu vào | Không có. |
| 4. Đầu ra | Tập 7 tên claim. |
| 5. Logic | Khởi tạo tập hợp tại import; `_add_custom_claims()` dùng phép kiểm tra membership. Đây là set mutable, không phải frozenset. |
| 6. Các thuộc tính | `sub`, `type`, `jti`, `iat`, `exp`, `iss`, `aud`. Không bao gồm `roles`. |
| 7. Các phương thức | Không áp dụng (không định nghĩa class trong module). |
| 8. Nhiệm vụ | Ngăn custom claims ghi đè các claim dành riêng. |

## Hợp đồng payload JWT

| Claim | Nguồn khi tạo | Điều kiện khi decode |
| --- | --- | --- |
| `sub` | `user_id` | Bắt buộc; chuỗi không rỗng. |
| `type` | `"access"` | Bắt buộc; đúng `"access"`. |
| `roles` | `roles or []`; custom claim có thể ghi đè | Không bắt buộc; không kiểm tra kiểu ở module. |
| `jti` | UUID4 dạng chuỗi | Bắt buộc; không kiểm tra định dạng UUID riêng. |
| `iat` | Thời điểm UTC hiện tại | Bắt buộc; PyJWT xử lý theo cấu hình decode. |
| `exp` | iat cộng thời hạn cấu hình | Bắt buộc; PyJWT xác minh thời hạn. |
| `iss` | `settings.jwt_issuer` | Bắt buộc; đối chiếu issuer cấu hình. |
| `aud` | `settings.jwt_audience` | Bắt buộc; đối chiếu audience cấu hình. |

## Đối tượng phụ thuộc và hợp đồng sử dụng

| Đối tượng | Phân loại | Thuộc tính/phương thức sử dụng | Vai trò |
| --- | --- | --- | --- |
| `get_settings` | Function — config | `get_settings()` | Lấy Settings mặc định. |
| `Settings` | Class — config | `jwt_algorithm`, `jwt_access_token_expire_minutes`, `jwt_issuer`, `jwt_audience`, `jwt_private_key`, `jwt_public_key`, `jwt_secret_key` | Cung cấp cấu hình JWT. |
| `jwt` | Module — PyJWT | `encode()`, `decode()` | Ký và xác minh JWT. |
| `PyJWTError` | Class — exception | `except PyJWTError` | Nhận diện lỗi xác minh thuộc PyJWT. |
| `datetime`, `UTC`, `timedelta` | Python datetime | `datetime.now(UTC)`, `timedelta(minutes=...)` | Xác định thời điểm phát hành và hết hạn. |
| `uuid4` | Function — uuid | `str(uuid4())` | Tạo jti mới. |
| `JSONResponse` | Class — Starlette | `isinstance(...)` | Phân biệt response lỗi với dữ liệu thành công. |
| `error_response` | Function — responses | `error_response()` hoặc tham số HTTP 401 | Dựng lỗi chuẩn. |
| `Mapping` | ABC — collections.abc | `items()` | Giao diện claim bổ sung. |

## Quan hệ phụ thuộc và vòng đời

| Luồng | Thứ tự thực thi |
| --- | --- |
| Tạo JWT | `create_access_token()` → Settings → tạo payload → `_add_custom_claims()` → `_get_signing_key()` → `jwt.encode()`. |
| Xác minh JWT | `decode_access_token()` → `_get_verification_key()` → ASCII check → `jwt.decode()` → kiểm tra type và sub → payload hoặc response lỗi. |
| Khóa ES256 | Ký bằng private key; xác minh bằng public key. |
| Khóa nhánh còn lại | Cả ký và xác minh đều lấy secret key. |
| Lỗi xác thực | Token không ASCII, PyJWTError hoặc type/sub không hợp lệ → `_invalid_access_token()` → HTTP 401. |
| Thiếu khóa | Helper lấy khóa → `error_response()` → HTTP 500 mặc định. |

## Nguồn mã tham chiếu

- Source: [`access_token.py`](https://github.com/daovanhung-dev/Study2Work/blob/22921db1d0e0a3e8cd4f40212c13c0fcef8434ba/apps/study-server/app/core/security/access_token.py).
- Commit: `22921db1d0e0a3e8cd4f40212c13c0fcef8434ba`.
- Blob SHA: `d5b328fa85d1bbeb3c1a14bd775c81359627acd4`.
