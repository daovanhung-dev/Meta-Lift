# KIẾN TRÚC CORE DỰ ÁN BACKEND

## I. Mô tả tổng quan

- Phần này phụ trách thiết kế các đối tượng, phương thức để cả hệ thống sử dụng xuyên suốt quá trình vận hành hệ thống
- Các phần sẽ có như sau:
  1. constants.py: Mô tả các thuộc tính cố định dùng xuyên suốt trong hệ thống.
  2. config.py: Cấu hình chuyển đổi các thuộc tính từ constants.py và .env hoặc từ nhiều nguồn khác để đóng gói thành một đối tượng.
  3. response.py: Định nghĩa các hàm chuyên xử lý trả về các trường hợp xử lý data của api.
  4. middleware.py: Nơi định nghĩa các phương thức xử lý tiếp nhận được nhận từ clients.
  5. database.py: Cấu hình các phương thức truy vấn tới database
  6. security/access_token.py: Tạo và xác minh JWT access token theo thuật toán, issuer và audience trong cấu hình Study.
  7. security/password.py: Băm mật khẩu mới bằng Argon2id và xác minh cả định dạng Argon2id lẫn bcrypt cũ còn được hỗ trợ.
  8. security/refresh_access.py: Tạo refresh token ngẫu nhiên, băm token bằng HMAC và so sánh hash theo cách an toàn trước tấn công thời gian.

## II. /config.py

1. Khởi tạo đối tượng

   ```
   Settings(BaseModel)
   ```

   => Chuyên đóng gói các data từ tất cả các nguồn tại đây và sẵn sàng đi vào sử dụng trong quá trình vận hành.
2. Phương thức: Chuyển đổi kiểu dữ liệu, chuẩn hóa data, đóng gói data đơn lẻ thành đối tượng.
3. Không thực hiện: Tính toán, thực hiện logic, truy vấn database, vvv..

## III. /responses.py

### 1. Class `ErrorDetail`

- Mô tả một lỗi kiểm tra hoặc lỗi nghiệp vụ an toàn có thể trả cho client.
- Các trường ngoài schema bị từ chối để tránh vô tình đưa dữ liệu không được hỗ trợ vào response.
- Class có các thuộc tính sau:

```python
field: str | None = None
code: str
message: str
```

### 2. Function `error_response()`

Hàm được sử dụng để trả về response khi xảy ra lỗi trong quá trình API hoạt động.

- **Input:**

```python
status_code: int = status.HTTP_500_INTERNAL_SERVER_ERROR,
business_code: str = "INTERNAL_SERVER_ERROR",
message: str = INTERNAL_ERROR_MESSAGE,
trace_id: str | None = None,
data: Any = None,
meta: Mapping[str, Any] | None = None,
errors: Sequence[ErrorDetail] = (),
headers: Mapping[str, str] | None = None,
```

- **Quy trình xử lý:**

  - Xác định `trace_id` theo thứ tự ưu tiên: tham số truyền vào → ContextVar → tạo UUID mới.
  - Sao chép `meta` và bổ sung danh sách lỗi vào `meta.fieldErrors` nếu có.
  - Chuẩn hóa HTTP header `X-Trace-Id`.
  - Sử dụng `jsonable_encoder()` để chuyển đổi dữ liệu sang định dạng tương thích với JSON.
- **Output:** `JSONResponse`

```python
JSONResponse(
    status_code=status_code,
    headers=response_headers,
    content=jsonable_encoder(
        {
            "success": False,
            "businessCode": business_code,
            "message": message,
            "data": data,
            "meta": response_meta,
            "traceId": resolved_trace_id,
        }
    ),
)
```

### 3. Function `success_response()`

Hàm được sử dụng để xây dựng response khi API thực hiện thành công một yêu cầu của client.

- **Input:**

```python
business_code: str,
message: str,
trace_id: str,
data: Any = None,
meta: Mapping[str, Any] | None = None,
```

- **Quy trình xử lý:**

  - Thiết lập trạng thái `success` thành `True`.
  - Sao chép `meta` để không thay đổi mapping gốc của caller.
  - Chuẩn hóa dữ liệu trả về theo cấu trúc response chung của hệ thống.
  - Sử dụng `trace_id` được truyền vào, không tự động khởi tạo Trace ID.
- **Output:** `dict[str, Any]`

```python
{
    "success": True,
    "businessCode": business_code,
    "message": message,
    "data": data,
    "meta": dict(meta or {}),
    "traceId": trace_id,
}
```

- **Lưu ý:** Khác với `error_response()`, hàm `success_response()` chỉ trả về dictionary, không trực tiếp khởi tạo HTTP response hoặc thiết lập HTTP header.

## IV. /database.py

### 1. Function `build_database_url()`

Hàm được sử dụng để xây dựng URL kết nối PostgreSQL từ cấu hình `Settings`, đảm bảo sử dụng driver `psycopg` tương thích với SQLAlchemy.

- **Input:**

```python
config: Settings
```

- **Quy trình xử lý:**

  - Lấy giá trị URL kết nối database từ `SecretStr`.
  - Sử dụng `make_url()` để phân tích URL.
  - Nếu driver là `postgresql`, chuyển thành `postgresql+psycopg`.
  - Giữ nguyên các thành phần và query parameters của URL.
- **Output:** `URL`

```python
return database_url
```

### 2. Function `_set_transaction_search_path()`

Hàm được sử dụng để thiết lập schema mặc định trong phạm vi transaction hiện tại của PostgreSQL.

- **Input:**

```python
schema: str
connection: Connection
```

- **Quy trình xử lý:**

  - Sử dụng `set_config()` để thiết lập `search_path`.
  - Sử dụng `quote_ident()` để xử lý tên schema an toàn.
  - Truyền tên schema thông qua bind parameter.
  - Giới hạn hiệu lực của `search_path` trong transaction hiện tại.
  - Không bắt hoặc bỏ qua lỗi phát sinh khi thực thi câu lệnh SQL.
- **Câu lệnh thực thi:**

```python
connection.execute(
    text("SELECT set_config('search_path', quote_ident(:schema), true)"),
    {"schema": schema},
)
```

- **Output:** `None`

### 3. Function `build_engine()`

Hàm được sử dụng để khởi tạo SQLAlchemy Engine, quản lý kết nối và connection pool giữa ứng dụng với database.

- **Input:**

```python
config: Settings
```

- **Quy trình xử lý:**

  - Xây dựng URL kết nối thông qua `build_database_url()`.
  - Bật `pool_pre_ping` để kiểm tra kết nối trước khi sử dụng.
  - Thiết lập số lượng kết nối trong pool thông qua `database_pool_size`.
  - Thiết lập số lượng kết nối bổ sung thông qua `database_max_overflow`.
  - Nếu database là PostgreSQL, đăng ký event listener để thiết lập `search_path` khi transaction bắt đầu.
- **Cấu hình Engine:**

```python
database_engine = create_engine(
    build_database_url(config),
    pool_pre_ping=True,
    pool_size=config.database_pool_size,
    max_overflow=config.database_max_overflow,
)
```

- **Output:** `Engine`

```python
return database_engine
```

### 4. Function `build_session_factory()`

Hàm được sử dụng để xây dựng Session Factory, phục vụ việc khởi tạo các Session kết nối và tương tác với database.

- **Input:**

```python
database_engine: Engine
```

- **Quy trình xử lý:**

  - Liên kết Session Factory với Engine được truyền vào.
  - Tắt `autoflush` để không tự động flush trước một số thao tác truy vấn.
  - Tắt `expire_on_commit` để giữ trạng thái object sau khi commit.
  - Sử dụng `Session` đồng bộ của SQLAlchemy.
- **Output:** `sessionmaker[Session]`

```python
return sessionmaker(
    bind=database_engine,
    autoflush=False,
    expire_on_commit=False,
    class_=Session,
)
```

### 5. Function `get_engine()`

Hàm được sử dụng để lấy Engine dùng chung trong tiến trình ứng dụng.

- **Input:** Không có.
- **Quy trình xử lý:**

  - Lấy cấu hình hệ thống thông qua `get_settings()`.
  - Khởi tạo Engine thông qua `build_engine()`.
  - Sử dụng `@lru_cache(maxsize=1)` để lưu Engine và tái sử dụng trong các lần gọi tiếp theo.
  - Chỉ khởi tạo Engine khi hàm được gọi lần đầu hoặc khi cache đã bị xóa.
- **Output:** `Engine`

```python
return build_engine(get_settings())
```

### 6. Function `get_session_factory()`

Hàm được sử dụng để lấy Session Factory dùng chung trong tiến trình ứng dụng.

- **Input:** Không có.
- **Quy trình xử lý:**

  - Lấy Engine thông qua `get_engine()`.
  - Khởi tạo Session Factory thông qua `build_session_factory()`.
  - Sử dụng `@lru_cache(maxsize=1)` để lưu và tái sử dụng Session Factory.
  - Cho phép các request sử dụng chung Factory nhưng khởi tạo Session riêng biệt.
- **Output:** `sessionmaker[Session]`

```python
return build_session_factory(get_engine())
```

### 7. Function `SessionLocal()`

Hàm được sử dụng để khởi tạo một Session mới từ Session Factory hiện tại, đồng thời duy trì khả năng tương thích với API cũ.

- **Input:** Không có.
- **Quy trình xử lý:**

  - Lấy Session Factory thông qua `get_session_factory()`.
  - Gọi Session Factory để khởi tạo một Session mới.
  - Trả Session cho caller sử dụng.
- **Output:** `Session`

```python
return get_session_factory()()
```

- **Lưu ý:** Caller chịu trách nhiệm đóng Session và quản lý transaction.

### 8. Function `get_db_from_factory()`

Hàm được sử dụng để cung cấp và quản lý vòng đời của Session từ Session Factory được truyền vào.

- **Input:**

```python
session_factory: sessionmaker[Session]
```

- **Quy trình xử lý:**

  - Khởi tạo Session từ Session Factory.
  - Sử dụng `yield` để cung cấp Session cho request hoặc caller.
  - Sử dụng khối `finally` để đảm bảo Session luôn được đóng khi generator kết thúc.
  - Không trực tiếp thực hiện commit hoặc rollback transaction.
- **Output:** `Generator[Session, None, None]`

```python
db = session_factory()

try:
    yield db
finally:
    db.close()
```

### 9. Function `get_db()`

Hàm được sử dụng làm Dependency Injection của FastAPI, cung cấp Session database cho từng request.

- **Input:** Không có.
- **Quy trình xử lý:**

  - Lấy Session Factory mặc định thông qua `get_session_factory()`.
  - Gọi `get_db_from_factory()` để khởi tạo và cung cấp Session.
  - Ủy quyền việc đóng Session cho `get_db_from_factory()`.
- **Output:** `Generator[Session, None, None]`

```python
yield from get_db_from_factory(get_session_factory())
```

- **Ví dụ sử dụng:**

```python
from fastapi import Depends
from sqlalchemy.orm import Session

def get_users(db: Session = Depends(get_db)):
    ...
```

### 10. Function `execute_query()`

Hàm được sử dụng để thực thi trực tiếp câu lệnh SQL trên Session, hỗ trợ quá trình phát triển API và tương tác với database.

- **Input:**

```python
db: Session,
query: str,
params: Mapping[str, Any] | None = None,
```

- **Quy trình xử lý:**

  - Sử dụng `text()` để chuyển chuỗi SQL thành SQLAlchemy TextClause.
  - Chuyển đổi `params` thành dictionary.
  - Truyền các tham số vào câu lệnh SQL thông qua bind parameters.
  - Thực thi câu lệnh SQL thông qua `db.execute()`.
  - Không trực tiếp commit hoặc rollback transaction.
- **Output:** `Result[Any]`

```python
return db.execute(text(query), dict(params or {}))
```

- **Ví dụ sử dụng:**

```python
execute_query(
    db,
    "SELECT * FROM users WHERE id = :id",
    {"id": 1},
)
```

- **Lưu ý:** Bind parameters giúp ngăn chặn SQL Injection đối với các giá trị được bind. Không nối trực tiếp dữ liệu không tin cậy vào chuỗi `query`.

### 11. Function `query_one()`

Hàm được sử dụng để thực thi câu lệnh SQL và lấy bản ghi đầu tiên từ kết quả truy vấn.

- **Input:**

```python
db: Session,
query: str,
params: Mapping[str, Any] | None = None,
```

- **Quy trình xử lý:**

  - Thực thi câu lệnh SQL thông qua `execute_query()`.
  - Sử dụng `mappings()` để chuyển kết quả sang dạng mapping.
  - Sử dụng `first()` để lấy bản ghi đầu tiên.
  - Chuyển bản ghi thành dictionary.
  - Trả về `None` nếu không tồn tại bản ghi.
  - Không trực tiếp commit hoặc rollback transaction.
- **Output:** `dict[str, Any] | None`

```python
row = execute_query(db, query, params).mappings().first()

return dict(row) if row is not None else None
```

- **Ví dụ sử dụng:**

```python
user = query_one(
    db,
    "SELECT * FROM users WHERE id = :id",
    {"id": 1},
)
```

- **Ví dụ dữ liệu trả về:**

```python
{
    "id": 1,
    "username": "admin",
}
```

### 12. Function `query_many()`

Hàm được sử dụng để thực thi câu lệnh SQL và lấy toàn bộ bản ghi từ kết quả truy vấn.

- **Input:**

```python
db: Session,
query: str,
params: Mapping[str, Any] | None = None,
```

- **Quy trình xử lý:**

  - Thực thi câu lệnh SQL thông qua `execute_query()`.
  - Sử dụng `mappings()` để chuyển kết quả sang dạng mapping.
  - Sử dụng `all()` để lấy toàn bộ bản ghi.
  - Chuyển từng bản ghi thành dictionary.
  - Trả về danh sách rỗng nếu không tồn tại bản ghi.
  - Không trực tiếp commit hoặc rollback transaction.
- **Output:** `list[dict[str, Any]]`

```python
rows = execute_query(db, query, params).mappings().all()

return [dict(row) for row in rows]
```

- **Ví dụ sử dụng:**

```python
users = query_many(
    db,
    "SELECT * FROM users",
)
```

- **Ví dụ dữ liệu trả về:**

```python
[
    {
        "id": 1,
        "username": "admin",
    },
    {
        "id": 2,
        "username": "student",
    },
]
```

## V. /security/access_token.py

### 1. Các hằng số

```python
ACCESS_TOKEN_TYPE = "access"

RESERVED_CLAIMS = {
    "sub",
    "type",
    "jti",
    "iat",
    "exp",
    "iss",
    "aud",
}
```

- `ACCESS_TOKEN_TYPE`: Xác định loại token được sử dụng là access token.
- `RESERVED_CLAIMS`: Danh sách các claim dành riêng, không cho phép ghi đè thông qua claim tùy chỉnh.

### 2. Function `create_access_token()`

Hàm được sử dụng để khởi tạo và ký JWT access token phục vụ quá trình xác thực người dùng.

- **Input:**

```python
user_id: str,
roles: list[str] | None = None,
claims: Mapping[str, Any] | None = None,
```

- **Quy trình xử lý:**

  - Lấy cấu hình hệ thống thông qua `get_settings()`.
  - Lấy thời gian hiện tại theo múi giờ UTC.
  - Khởi tạo payload chứa thông tin người dùng và các claim bắt buộc.
  - Tạo UUID để định danh token.
  - Thiết lập thời gian hết hạn theo cấu hình hệ thống.
  - Bổ sung các claim tùy chỉnh thông qua `_add_custom_claims()`.
  - Lấy khóa ký thông qua `_get_signing_key()`.
  - Trả về response lỗi nếu không có khóa ký.
  - Sử dụng `jwt.encode()` để ký và tạo access token.
- **Cấu trúc Payload:**

```python
payload: dict[str, Any] = {
    "sub": user_id,
    "type": ACCESS_TOKEN_TYPE,
    "roles": roles or [],
    "jti": str(uuid4()),
    "iat": now,
    "exp": now + timedelta(
        minutes=settings.jwt_access_token_expire_minutes,
    ),
    "iss": settings.jwt_issuer,
    "aud": settings.jwt_audience,
}
```

- **Ý nghĩa các thuộc tính:**

| Claim     | Ý nghĩa                                                |
| --------- | -------------------------------------------------------- |
| `sub`   | Định danh người dùng sở hữu token.                |
| `type`  | Loại token.                                             |
| `roles` | Danh sách vai trò của người dùng.                  |
| `jti`   | Định danh duy nhất của token.                        |
| `iat`   | Thời điểm phát hành token.                          |
| `exp`   | Thời điểm hết hạn token.                            |
| `iss`   | Định danh đơn vị phát hành token.                 |
| `aud`   | Định danh đối tượng được phép sử dụng token. |

- **Output:** `str | JSONResponse`

```python
return jwt.encode(
    payload,
    signing_key,
    algorithm=settings.jwt_algorithm,
)
```

- Trả về chuỗi JWT nếu tạo token thành công.
- Trả về `JSONResponse` với HTTP 500 nếu thiếu khóa ký.

### 3. Function `decode_access_token()`

Hàm được sử dụng để giải mã và xác minh tính hợp lệ của JWT access token.

- **Input:**

```python
token: str
```

- **Quy trình xử lý:**

  - Lấy cấu hình hệ thống thông qua `get_settings()`.
  - Lấy khóa xác minh thông qua `_get_verification_key()`.
  - Trả về response lỗi nếu thiếu khóa xác minh.
  - Kiểm tra token chỉ chứa ký tự ASCII.
  - Giải mã và xác minh chữ ký JWT.
  - Kiểm tra thuật toán, issuer, audience và thời hạn token.
  - Kiểm tra sự tồn tại của các claim bắt buộc.
  - Kiểm tra `type` phải có giá trị `access`.
  - Kiểm tra `sub` phải là chuỗi không rỗng.
  - Trả về response HTTP 401 nếu quá trình xác minh thất bại hoặc token không hợp lệ.
- **Cấu hình xác minh token:**

```python
payload = jwt.decode(
    token,
    verification_key,
    algorithms=[settings.jwt_algorithm],
    issuer=settings.jwt_issuer,
    audience=settings.jwt_audience,
    options={
        "require": [
            "sub",
            "type",
            "jti",
            "iat",
            "exp",
            "iss",
            "aud",
        ],
    },
)
```

- **Output:** `dict[str, Any] | JSONResponse`

```python
return payload
```

- Trả về dictionary chứa payload nếu token hợp lệ.
- Trả về `JSONResponse` với HTTP 401 nếu token không hợp lệ hoặc hết hạn.
- Trả về `JSONResponse` với HTTP 500 nếu thiếu khóa xác minh.

### 4. Function `_add_custom_claims()`

Hàm nội bộ được sử dụng để bổ sung các claim tùy chỉnh vào payload JWT mà không cho phép ghi đè các claim dành riêng.

- **Input:**

```python
payload: dict[str, Any],
claims: Mapping[str, Any] | None,
```

- **Quy trình xử lý:**

  - Kết thúc hàm nếu không có claim bổ sung.
  - Duyệt qua danh sách claim được truyền vào.
  - Kiểm tra tên claim có thuộc `RESERVED_CLAIMS` hay không.
  - Bỏ qua các claim dành riêng.
  - Bổ sung hoặc cập nhật các claim hợp lệ vào payload.
- **Câu lệnh thực thi:**

```python
if not claims:
    return

for key, value in claims.items():
    if key not in RESERVED_CLAIMS:
        payload[key] = value
```

- **Output:** `None`
- **Lưu ý:**

  - Hàm thay đổi trực tiếp dictionary `payload`.
  - Claim `roles` không thuộc `RESERVED_CLAIMS`, do đó có thể bị ghi đè bởi claim tùy chỉnh.

### 5. Function `_get_signing_key()`

Hàm nội bộ được sử dụng để lấy khóa ký JWT tương ứng với thuật toán được cấu hình trong hệ thống.

- **Input:** Không có.
- **Quy trình xử lý:**

  - Lấy cấu hình hệ thống thông qua `get_settings()`.
  - Nếu thuật toán là `ES256`, lấy private key.
  - Nếu thuật toán không phải `ES256`, lấy secret key.
  - Chuyển đổi giá trị khóa thành chuỗi thông qua `_secret_value()`.
  - Trả về response lỗi nếu khóa ký không tồn tại hoặc rỗng.
- **Cơ chế lựa chọn khóa:**

| Thuật toán | Khóa ký   | Cấu hình                   |
| ------------ | ----------- | ---------------------------- |
| `ES256`    | Private Key | `settings.jwt_private_key` |
| `HS256`    | Secret Key  | `settings.jwt_secret_key`  |

- **Output:** `str | JSONResponse`

```python
return private_key
```

Hoặc:

```python
return secret_key
```

Nếu thiếu khóa:

```python
return error_response()
```

### 6. Function `_get_verification_key()`

Hàm nội bộ được sử dụng để lấy khóa xác minh chữ ký JWT tương ứng với thuật toán được cấu hình trong hệ thống.

- **Input:** Không có.
- **Quy trình xử lý:**

  - Lấy cấu hình hệ thống thông qua `get_settings()`.
  - Nếu thuật toán là `ES256`, lấy public key.
  - Nếu thuật toán không phải `ES256`, lấy secret key.
  - Chuyển đổi giá trị khóa thành chuỗi thông qua `_secret_value()`.
  - Trả về response lỗi nếu khóa xác minh không tồn tại hoặc rỗng.
- **Cơ chế lựa chọn khóa:**

| Thuật toán | Khóa xác minh | Cấu hình                  |
| ------------ | --------------- | --------------------------- |
| `ES256`    | Public Key      | `settings.jwt_public_key` |
| `HS256`    | Secret Key      | `settings.jwt_secret_key` |

- **Output:** `str | JSONResponse`

```python
return public_key
```

Hoặc:

```python
return secret_key
```

Nếu thiếu khóa:

```python
return error_response()
```

### 7. Function `_secret_value()`

Hàm nội bộ được sử dụng để chuẩn hóa các giá trị bí mật thành chuỗi có thể sử dụng bởi thư viện JWT.

- **Input:**

```python
value: Any
```

- **Quy trình xử lý:**

  - Trả về `None` nếu giá trị đầu vào là `None`.
  - Kiểm tra đối tượng có phương thức `get_secret_value()` hay không.
  - Nếu có, sử dụng phương thức này để lấy giá trị bí mật.
  - Trả về `None` nếu giá trị bí mật là `None`.
  - Chuyển giá trị còn lại thành chuỗi thông qua `str()`.
- **Output:** `str | None`

```python
if value is None:
    return None

if hasattr(value, "get_secret_value"):
    secret_value = value.get_secret_value()
    return None if secret_value is None else str(secret_value)

return str(value)
```

### 8. Function `_invalid_access_token()`

Hàm nội bộ được sử dụng để xây dựng response lỗi xác thực thống nhất khi access token không hợp lệ hoặc đã hết hạn.

- **Input:** Không có.
- **Quy trình xử lý:**

  - Gọi `error_response()` để xây dựng response lỗi chuẩn của hệ thống.
  - Thiết lập HTTP status code là `401 Unauthorized`.
  - Thiết lập mã lỗi nghiệp vụ là `DESIGN_AUTHENTICATION_REQUIRED`.
  - Sử dụng thông báo lỗi chung, không tiết lộ chi tiết nguyên nhân xác minh thất bại.
- **Output:** `JSONResponse`

```python
return error_response(
    status_code=401,
    business_code="DESIGN_AUTHENTICATION_REQUIRED",
    message="Token không hợp lệ hoặc đã hết hạn.",
)
```

## VI. /security/password.py

### 1. Cấu hình thuật toán băm mật khẩu

```python
_password_hasher = PasswordHasher(
    time_cost=3,
    memory_cost=64 * 1024,
    parallelism=1,
)
```

Hệ thống sử dụng Argon2id làm thuật toán băm mật khẩu chính, đồng thời hỗ trợ xác minh mật khẩu được băm bằng bcrypt từ hệ thống cũ.

| Tham số        | Giá trị     | Ý nghĩa                                                     |
| --------------- | ------------- | ------------------------------------------------------------- |
| `time_cost`   | `3`         | Số vòng lặp xử lý của thuật toán.                     |
| `memory_cost` | `65536 KiB` | Dung lượng bộ nhớ sử dụng khi băm mật khẩu (64 MiB). |
| `parallelism` | `1`         | Mức độ xử lý song song của thuật toán.                |

Cấu hình biểu thức chính quy để kiểm tra định dạng hash bcrypt:

```python
_BCRYPT_HASH_PATTERN = re.compile(
    r"\$2[aby]\$(?:0[4-9]|[12][0-9]|3[01])\$"
    r"[./A-Za-z0-9]{21}[.Oeu][./A-Za-z0-9]{30}[.CGKOSWaeimquy26]\Z"
)
```

- Kiểm tra tiền tố bcrypt: `$2a$`, `$2b$`, `$2y$`.
- Kiểm tra cost factor trong khoảng từ 04 đến 31.
- Kiểm tra độ dài và tập ký tự hợp lệ của hash.
- Kiểm tra định dạng trước khi thực hiện xác minh mật khẩu.

### 2. Function `hash_password()`

Hàm được sử dụng để băm mật khẩu mới bằng thuật toán Argon2id trước khi lưu trữ vào database.

- **Input:**

```python
password: str
```

- **Quy trình xử lý:**

  - Tiếp nhận mật khẩu gốc.
  - Tự động tạo salt ngẫu nhiên thông qua PasswordHasher.
  - Thực hiện băm mật khẩu bằng thuật toán Argon2id theo cấu hình hiện hành.
  - Trả về chuỗi hash chứa thông tin thuật toán, phiên bản, tham số, salt và giá trị băm.
- **Output:** `str`

```python
return _password_hasher.hash(password)
```

- **Cấu trúc hash trả về:**

```text
$argon2id$v=19$m=65536,t=3,p=1$<salt>$<hash>
```

- **Lưu ý:** Hàm băm mật khẩu một chiều, không phải mã hóa mật khẩu và không thể giải mã hash để lấy lại mật khẩu gốc.

### 3. Function `verify_password()`

Hàm được sử dụng để xác minh mật khẩu người dùng với mật khẩu đã được băm và lưu trữ trong database.

- **Input:**

```python
password: str,
hashed_password: str,
algorithm: str | None = None,
```

- **Quy trình xử lý:**

  - Chuẩn hóa tên thuật toán thành chữ in hoa.
  - Nếu thuật toán được chỉ định là `ARGON2` hoặc `ARGON2ID`, gọi `_verify_argon2()`.
  - Nếu thuật toán được chỉ định là `BCRYPT`, gọi `_verify_bcrypt()`.
  - Trả về `False` nếu thuật toán được chỉ định không được hỗ trợ.
  - Nếu không chỉ định thuật toán, tự động nhận diện thông qua tiền tố của hash.
  - Trả về kết quả xác minh mật khẩu.
- **Cơ chế lựa chọn thuật toán:**

| Algorithm                     | Tiền tố hash               | Hàm xác minh       |
| ----------------------------- | ---------------------------- | -------------------- |
| `ARGON2` hoặc `ARGON2ID` | `$argon2`                  | `_verify_argon2()` |
| `BCRYPT`                    | `$2a$`, `$2b$`, `$2y$` | `_verify_bcrypt()` |
| Không được hỗ trợ       | Không xác định           | Trả về `False`   |

- **Output:** `bool`

```python
return _verify_argon2(password, hashed_password)
```

Hoặc:

```python
return _verify_bcrypt(password, hashed_password)
```

- `True`: Mật khẩu khớp với hash đã lưu.
- `False`: Mật khẩu không khớp, hash không hợp lệ hoặc thuật toán không được hỗ trợ.
- **Lưu ý:** Khi `algorithm` được cung cấp, hàm ưu tiên thuật toán được chỉ định thay vì tự động nhận diện từ tiền tố hash.

### 4. Function `needs_password_rehash()`

Hàm được sử dụng để kiểm tra mật khẩu đã được băm trong database có cần nâng cấp sang thuật toán hoặc cấu hình băm hiện hành hay không.

- **Input:**

```python
hashed_password: str,
algorithm: str | None = None,
```

- **Quy trình xử lý:**

  - Chuẩn hóa tên thuật toán thành chữ in hoa.
  - Nếu thuật toán là `BCRYPT`, đánh dấu cần tạo hash mới.
  - Nếu thuật toán là `ARGON2` hoặc `ARGON2ID`, gọi `_needs_argon2_rehash()` để kiểm tra tham số.
  - Nếu thuật toán được chỉ định không được hỗ trợ, đánh dấu cần tạo hash mới.
  - Nếu không chỉ định thuật toán, kiểm tra tiền tố của hash.
  - Đối với hash Argon2, so sánh cấu hình đã lưu với cấu hình hiện hành.
- **Các trường hợp cần Rehash:**

| Trường hợp                                    | Kết quả |
| ------------------------------------------------ | --------- |
| Hash sử dụng bcrypt                            | `True`  |
| Hash Argon2 sử dụng tham số cũ               | `True`  |
| Hash Argon2 sử dụng cấu hình hiện hành     | `False` |
| Thuật toán không được hỗ trợ             | `True`  |
| Hash không đúng định dạng được hỗ trợ | `True`  |

- **Output:** `bool`

```python
return _needs_argon2_rehash(hashed_password)
```

- `True`: Cần tạo lại hash mật khẩu.
- `False`: Không cần tạo lại hash mật khẩu.
- **Lưu ý:** Hàm chỉ kiểm tra nhu cầu rehash, không trực tiếp tạo hash mới hoặc cập nhật database.

### 5. Function `_needs_argon2_rehash()`

Hàm nội bộ được sử dụng để kiểm tra cấu hình của hash Argon2 đã lưu có còn phù hợp với cấu hình PasswordHasher hiện hành hay không.

- **Input:**

```python
hashed_password: str
```

- **Quy trình xử lý:**

  - Sử dụng `check_needs_rehash()` để kiểm tra các tham số của hash.
  - So sánh loại thuật toán, phiên bản và các tham số băm với cấu hình hiện hành.
  - Xử lý ngoại lệ nếu hash không hợp lệ hoặc kiểu dữ liệu không được hỗ trợ.
  - Đánh dấu cần rehash nếu xảy ra các ngoại lệ được xử lý.
- **Output:** `bool`

```python
try:
    return _password_hasher.check_needs_rehash(hashed_password)
except (InvalidHashError, TypeError):
    return True
```

### 6. Function `_verify_argon2()`

Hàm nội bộ được sử dụng để xác minh mật khẩu với hash Argon2 thông qua PasswordHasher.

- **Input:**

```python
password: str,
hashed_password: str,
```

- **Quy trình xử lý:**

  - Tiếp nhận mật khẩu gốc và hash đã lưu.
  - Sử dụng `_password_hasher.verify()` để xác minh mật khẩu.
  - Trả về `True` nếu mật khẩu khớp.
  - Xử lý các ngoại lệ phát sinh trong quá trình xác minh.
  - Trả về `False` nếu mật khẩu sai, hash không hợp lệ hoặc xảy ra lỗi xác minh được xử lý.
- **Các ngoại lệ được xử lý:**

| Exception               | Ý nghĩa                                 |
| ----------------------- | ----------------------------------------- |
| `VerifyMismatchError` | Mật khẩu không khớp với hash.        |
| `VerificationError`   | Xảy ra lỗi trong quá trình xác minh. |
| `InvalidHashError`    | Hash không hợp lệ.                     |

- **Output:** `bool`

```python
try:
    return _password_hasher.verify(
        hashed_password,
        password,
    )
except (
    VerifyMismatchError,
    VerificationError,
    InvalidHashError,
):
    return False
```

### 7. Function `_verify_bcrypt()`

Hàm nội bộ được sử dụng để xác minh mật khẩu với hash bcrypt, đảm bảo khả năng tương thích với dữ liệu mật khẩu từ hệ thống cũ.

- **Input:**

```python
password: str,
hashed_password: str,
```

- **Quy trình xử lý:**

  - Kiểm tra mật khẩu và hash có kiểu dữ liệu `str` hay không.
  - Kiểm tra định dạng hash thông qua `_BCRYPT_HASH_PATTERN`.
  - Chuyển mật khẩu sang bytes bằng UTF-8.
  - Chuyển hash sang bytes bằng ASCII.
  - Trả về `False` nếu xảy ra lỗi mã hóa ký tự.
  - Kiểm tra độ dài mật khẩu sau khi chuyển sang bytes.
  - Từ chối mật khẩu vượt quá giới hạn 72 bytes của bcrypt.
  - Sử dụng `bcrypt.checkpw()` để xác minh mật khẩu.
- **Output:** `bool`

```python
if not isinstance(password, str) or not isinstance(hashed_password, str):
    return False

if not _BCRYPT_HASH_PATTERN.fullmatch(hashed_password):
    return False

try:
    password_bytes = password.encode("utf-8")
    hash_bytes = hashed_password.encode("ascii")
except UnicodeEncodeError:
    return False

if len(password_bytes) > 72:
    return False

return bcrypt.checkpw(password_bytes, hash_bytes)
```

- **Lưu ý:**
  - Giới hạn 72 bytes không đồng nghĩa với 72 ký tự.
  - Hàm từ chối mật khẩu vượt quá giới hạn thay vì tự động cắt ngắn mật khẩu.
  - Bcrypt chỉ được sử dụng để xác minh mật khẩu cũ, không được sử dụng để tạo hash mới trong module này.

### 8. Quy trình nâng cấp mật khẩu

Hệ thống hỗ trợ nâng cấp dần các mật khẩu được băm bằng bcrypt hoặc Argon2 sử dụng cấu hình cũ sang Argon2id với cấu hình hiện hành.

Quy trình được thực hiện tại tầng nghiệp vụ:

1. Tiếp nhận thông tin đăng nhập.
2. Lấy hash mật khẩu và thuật toán đã lưu từ database.
3. Sử dụng `verify_password()` để xác minh mật khẩu.
4. Nếu xác minh thành công, sử dụng `needs_password_rehash()` để kiểm tra nhu cầu nâng cấp.
5. Nếu cần nâng cấp, sử dụng `hash_password()` để tạo hash mới.
6. Cập nhật hash và thuật toán mới vào database.

- **Ví dụ sử dụng:**

```python
if verify_password(
    password=password,
    hashed_password=stored_hash,
    algorithm=stored_algorithm,
):
    if needs_password_rehash(
        hashed_password=stored_hash,
        algorithm=stored_algorithm,
    ):
        new_hash = hash_password(password)
        new_algorithm = "ARGON2ID"
```

- Chỉ thực hiện rehash sau khi xác minh mật khẩu thành công.
- Không thể chuyển đổi trực tiếp hash bcrypt thành hash Argon2id nếu không có mật khẩu gốc.
- Việc cập nhật database và quản lý transaction thuộc trách nhiệm của tầng nghiệp vụ.


## VII. /security/refresh_token.py

### 1. Function `generate_refresh_token()`

Hàm được sử dụng để tạo refresh token ngẫu nhiên, phục vụ quá trình cấp lại access token khi access token hết hạn.

- **Input:** Không có.
- **Quy trình xử lý:**

  - Sử dụng module `secrets` để sinh dữ liệu ngẫu nhiên an toàn về mặt mật mã.
  - Khởi tạo 48 bytes dữ liệu ngẫu nhiên.
  - Chuyển đổi dữ liệu thành chuỗi URL-safe Base64.
  - Trả về refresh token gốc để cấp cho client.
- **Output:** `str`

```python
return secrets.token_urlsafe(48)
```

- **Đặc điểm của Refresh Token:**

| Thuộc tính                         | Giá trị                       |
| ------------------------------------ | ------------------------------- |
| Loại token                          | Opaque Token                    |
| Nguồn ngẫu nhiên                  | Cryptographically Secure Random |
| Kích thước dữ liệu ngẫu nhiên | 48 bytes                        |
| Entropy                              | 384 bits                        |
| Độ dài chuỗi token               | 64 ký tự                      |
| Định dạng                         | URL-safe Base64                 |

- **Lưu ý:**
  - Refresh token không chứa payload như JWT.
  - Token gốc không được lưu trực tiếp trong database.
  - Thời gian hết hạn và trạng thái token được quản lý tại tầng nghiệp vụ.

### 2. Function `hash_refresh_token()`

Hàm được sử dụng để tạo hash của refresh token bằng HMAC-SHA256 kết hợp với pepper trước khi lưu trữ vào database.

- **Input:**

```python
token: str
```

- **Quy trình xử lý:**

  - Lấy pepper thông qua `_get_refresh_token_pepper()`.
  - Trả về response lỗi nếu pepper chưa được cấu hình.
  - Chuyển pepper thành bytes thông qua UTF-8.
  - Chuyển refresh token thành bytes thông qua UTF-8.
  - Sử dụng HMAC kết hợp với thuật toán SHA-256 để tạo digest.
  - Chuyển digest thành chuỗi hexadecimal.
- **Output:** `str | JSONResponse`

```python
return hmac.new(
    pepper.encode("utf-8"),
    token.encode("utf-8"),
    hashlib.sha256,
).hexdigest()
```

- Trả về chuỗi hash gồm 64 ký tự hexadecimal nếu thành công.
- Trả về `JSONResponse` với HTTP 500 nếu thiếu pepper.
- **Cơ chế tạo Hash:**

```text
Refresh Token + Secret Pepper
            |
            v
       HMAC-SHA256
            |
            v
    Hexadecimal Digest
            |
            v
         Database
```

- **Lưu ý:**
  - Cùng một token và pepper sẽ tạo ra cùng một giá trị hash.
  - Pepper phải được lưu trữ an toàn và tách biệt khỏi database.
  - Việc thay đổi pepper sẽ làm các refresh token đã lưu không thể được xác minh bằng pepper mới.
  - HMAC-SHA256 không phải thuật toán mã hóa có thể đảo ngược.

### 3. Function `compare_refresh_token()`

Hàm được sử dụng để xác minh refresh token do client cung cấp với hash refresh token đã được lưu trữ trong database.

- **Input:**

```python
token: str,
stored_hash: str,
```

- **Quy trình xử lý:**

  - Tiếp nhận refresh token gốc từ client.
  - Sử dụng `hash_refresh_token()` để tạo lại hash của token.
  - Trả về response lỗi nếu quá trình tạo hash thất bại do thiếu pepper.
  - Sử dụng `hmac.compare_digest()` để so sánh hash vừa tạo với hash đã lưu.
  - Trả về kết quả xác minh.
- **Output:** `bool | JSONResponse`

```python
token_hash = hash_refresh_token(token)

if isinstance(token_hash, JSONResponse):
    return token_hash

return hmac.compare_digest(
    token_hash,
    stored_hash,
)
```

| Kết quả        | Ý nghĩa                                          |
| ---------------- | -------------------------------------------------- |
| `True`         | Refresh token khớp với hash đã lưu.           |
| `False`        | Refresh token không khớp với hash đã lưu.    |
| `JSONResponse` | Xảy ra lỗi cấu hình pepper, trả về HTTP 500. |

- **Lưu ý:**
  - Sử dụng `hmac.compare_digest()` thay vì toán tử `==` để giảm nguy cơ rò rỉ thông tin qua Timing Attack.
  - Hàm chỉ xác minh sự tương ứng giữa token và hash.
  - Không kiểm tra thời gian hết hạn, trạng thái thu hồi hoặc quyền sở hữu token.
  - `stored_hash` cần là chuỗi ASCII hợp lệ; hàm chưa xử lý ngoại lệ trực tiếp từ `hmac.compare_digest()`.

### 4. Function `_get_refresh_token_pepper()`

Hàm nội bộ được sử dụng để lấy pepper phục vụ quá trình tạo HMAC của refresh token.

- **Input:** Không có.
- **Quy trình xử lý:**

  - Lấy cấu hình hệ thống thông qua `get_settings()`.
  - Lấy giá trị `refresh_token_pepper` từ Settings.
  - Sử dụng `_secret_value()` để chuyển giá trị bí mật thành chuỗi.
  - Kiểm tra pepper có tồn tại và không rỗng.
  - Trả về response lỗi nếu pepper không hợp lệ.
- **Output:** `str | JSONResponse`

```python
settings = get_settings()

pepper = _secret_value(
    settings.refresh_token_pepper,
)

if not pepper:
    return error_response()

return pepper
```

- Trả về chuỗi pepper nếu đã được cấu hình.
- Trả về `JSONResponse` với HTTP 500 nếu pepper không tồn tại hoặc rỗng.
- **Lưu ý:**

  - Không cho phép tạo HMAC bằng pepper rỗng.
  - Không trả trực tiếp pepper về client.
  - Không ghi pepper vào log hoặc mã nguồn.
  - Hàm hiện tại chỉ kiểm tra sự tồn tại của pepper, chưa kiểm tra độ dài hoặc độ mạnh của pepper.

### 5. Function `_secret_value()`

Hàm nội bộ được sử dụng để lấy giá trị chuỗi từ cấu hình bí mật, hỗ trợ các đối tượng như `SecretStr` của Pydantic.

- **Input:**

```python
value: Any
```

- **Quy trình xử lý:**

  - Trả về `None` nếu giá trị đầu vào là `None`.
  - Kiểm tra đối tượng có phương thức `get_secret_value()` hay không.
  - Nếu có, sử dụng phương thức này để lấy giá trị bí mật.
  - Trả về `None` nếu giá trị bí mật là `None`.
  - Chuyển giá trị còn lại thành chuỗi thông qua `str()`.
- **Output:** `str | None`

```python
if value is None:
    return None

if hasattr(value, "get_secret_value"):
    secret_value = value.get_secret_value()
    return None if secret_value is None else str(secret_value)

return str(value)
```

### 6. Quy trình cấp Refresh Token

Quy trình sử dụng các hàm của module tại tầng nghiệp vụ khi người dùng đăng nhập thành công:

1. Sử dụng `generate_refresh_token()` để tạo refresh token mới.
2. Sử dụng `hash_refresh_token()` để tạo hash của token.
3. Kiểm tra kết quả tạo hash.
4. Lưu hash cùng thông tin phiên đăng nhập vào database.
5. Trả refresh token gốc về client.

- **Ví dụ sử dụng:**

```python
refresh_token = generate_refresh_token()

refresh_token_hash = hash_refresh_token(refresh_token)

if isinstance(refresh_token_hash, JSONResponse):
    return refresh_token_hash
```

- Refresh token gốc được cấp cho client.
- Hash của refresh token được lưu trong database.
- Việc lưu trữ, thiết lập thời hạn và quản lý phiên đăng nhập thuộc trách nhiệm của tầng nghiệp vụ.

### 7. Quy trình xác minh Refresh Token

Quy trình đề xuất khi client gửi yêu cầu cấp lại access token:

1. Tiếp nhận refresh token từ client.
2. Tìm kiếm bản ghi phiên đăng nhập tương ứng trong database.
3. Kiểm tra thời gian hết hạn và trạng thái thu hồi của token.
4. Sử dụng `compare_refresh_token()` để xác minh token với hash đã lưu.
5. Kiểm tra kết quả xác minh và xử lý lỗi nếu có.
6. Cấp access token mới nếu toàn bộ điều kiện xác thực được đáp ứng.
7. Thực hiện Refresh Token Rotation nếu hệ thống áp dụng cơ chế này.

- **Ví dụ xác minh token:**

```python
result = compare_refresh_token(
    token=refresh_token,
    stored_hash=stored_hash,
)

if isinstance(result, JSONResponse):
    return result

if not result:
    return error_response(
        status_code=401,
        business_code="INVALID_REFRESH_TOKEN",
        message="Refresh token không hợp lệ.",
    )
```

### 8. So sánh Access Token và Refresh Token

| Tiêu chí                | Access Token                              | Refresh Token                              |
| ------------------------- | ----------------------------------------- | ------------------------------------------ |
| Định dạng              | JWT                                       | Opaque Token                               |
| Phương thức khởi tạo | `jwt.encode()`                          | `secrets.token_urlsafe()`                |
| Thuật toán              | ES256 hoặc HS256                         | HMAC-SHA256 để tạo hash                 |
| Mục đích               | Xác thực request                        | Cấp lại access token                     |
| Payload                   | Có                                       | Không                                     |
| Phương thức xác minh  | Xác minh chữ ký và claims             | So sánh hash                              |
| Thời gian hết hạn      | Claim `exp`                             | Quản lý tại tầng nghiệp vụ           |
| Lưu trữ phía server    | Không được quy định tại module JWT | Hash của token theo thiết kế            |
| Khóa bí mật            | Private Key hoặc Secret Key              | Pepper                                     |
| Thu hồi token            | Cần cơ chế bổ sung                    | Có thể quản lý qua phiên đăng nhập |

### 9. Lưu ý kỹ thuật

- Refresh token được sinh bằng nguồn ngẫu nhiên an toàn về mặt mật mã.
- Sử dụng 48 bytes dữ liệu ngẫu nhiên, tương đương 384 bits entropy.
- Sử dụng HMAC-SHA256 kết hợp với pepper để bảo vệ token khi lưu trữ.
- Không lưu trữ refresh token gốc trong database.
- Không ghi refresh token hoặc pepper vào log.
- Sử dụng `hmac.compare_digest()` để giảm nguy cơ Timing Attack.
- Cần quản lý thời gian hết hạn và trạng thái thu hồi refresh token tại tầng nghiệp vụ.
- Nên áp dụng Refresh Token Rotation và phát hiện hành vi tái sử dụng token đã bị thu hồi.
- Cần quản lý việc thay đổi pepper để tránh vô hiệu hóa ngoài ý muốn các phiên đăng nhập đang hoạt động.
- Module chỉ chịu trách nhiệm tạo token, tạo hash, xác minh token và lấy pepper.
- Module không trực tiếp quản lý database, transaction, phiên đăng nhập, thời hạn token hoặc cơ chế thu hồi.
- Cần phân biệt kiểu trả về `JSONResponse` và `bool` khi sử dụng `compare_refresh_token()`, tránh coi response lỗi là kết quả xác thực thành công.
