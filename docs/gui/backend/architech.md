
# STUDY SERVER – TECHNOLOGY, ARCHITECTURE & CODING RULES

## 1. Technology Stack

- **Programming Language:** Python 3.12–3.14.
- **Backend Framework:** FastAPI.
- **ASGI Server:** Uvicorn.
- **Database:** PostgreSQL (Neon).
- **Database Access:** SQLAlchemy 2.x, Psycopg3.
- **Data Validation:** Pydantic.
- **Database Migration:** Alembic, SQL Migration.
- **Authentication:** JWT ES256, Opaque Refresh Token.
- **Password Security:** Argon2id.
- **Package Management:** uv.
- **Testing:** Pytest, HTTPX.
- **Code Quality:** Ruff, Mypy Strict.

## 2. Architecture

Hệ thống sử dụng Modular Layered Architecture, kết hợp Actor-based Architecture và API-per-module Architecture.

Mỗi API được tổ chức thành một module độc lập, phân tách rõ ràng giữa khai báo dữ liệu, validation, truy vấn database và xử lý nghiệp vụ. Các thành phần hạ tầng được tập trung tại Core Layer, các chức năng tái sử dụng được tổ chức tại Utils và Service Layer.

### Cấu trúc thư mục

```YAML
backend/
├── app/
│   ├── main.py
│   ├── api/
│   │   └── v1.py
│   ├── core/
│   │   ├── constants.py
│   │   ├── config.py
│   │   ├── database.py
│   │   ├── middleware.py
│   │   ├── responses.py
│   │   ├── trace.py
│   │   └── security/
│   ├── utils/
│   │   ├── auth.py
│   │   └── validate.py
│   ├── service/
│   └── modules/
│       ├── guest/
│       ├── student/
│       ├── shared/
│       ├── mentor/
│       └── admin/
├── tests/
├── scripts/
├── pyproject.toml
└── uv.lock
```

## 3. Trách nhiệm của từng thành phần

### Application Layer

- `main.py`: Khởi tạo ứng dụng, đăng ký router, middleware, exception handler và dependency.

### Routing Layer

- `api/v1.py`: Khai báo endpoint, HTTP method, request/response model và dependency injection. Không chứa business logic.

### Core Layer

- `constants.py`: Khai báo hằng số và giá trị cấu hình mặc định.
- `config.py`: Quản lý và kiểm tra cấu hình hệ thống.
- `database.py`: Quản lý database engine, connection pool, session và các hàm truy vấn dùng chung.
- `middleware.py`: Xử lý middleware và exception toàn hệ thống.
- `responses.py`: Chuẩn hóa cấu trúc response thành công và thất bại.
- `trace.py`: Quản lý Trace ID phục vụ truy vết request.
- `security/`: Cung cấp các thành phần bảo mật, mã hóa, password hashing và token.

### Utility Layer

- `utils/auth.py`: Cung cấp các chức năng authentication, authorization và xử lý token dùng chung.
- `utils/validate.py`: Cung cấp các chức năng kiểm tra và chuẩn hóa dữ liệu dùng chung.

### Service Layer

- `service/`: Cung cấp các adapter tích hợp dịch vụ bên ngoài như AI, Email, Storage khi có nhu cầu nghiệp vụ.

### Module Layer

Phân chia các API theo từng nhóm đối tượng: Guest, Student, Shared, Mentor và Admin. Mỗi API có một package riêng, chịu trách nhiệm xử lý nghiệp vụ tương ứng.

## 4. Cấu trúc của một API

```text
api_<number>_<feature>/
├── __init__.py
├── models.py
├── validate.py
├── query.py
└── view.py
```

- `models.py`: Chỉ khai báo model, field, kiểu dữ liệu, giá trị mặc định, cấu hình model và chuyển đổi dữ liệu.
- `validate.py`: Kiểm tra tính hợp lệ và chuẩn hóa dữ liệu đầu vào.
- `query.py`: Chỉ khai báo các hằng số câu lệnh SQL.
- `view.py`: Điều phối nghiệp vụ, phân quyền, truy vấn database, gọi service, quản lý transaction và trả về response.
- `__init__.py`: Định nghĩa Python package.

Các file `validate.py` và `query.py` được sử dụng khi API có nhu cầu validation riêng hoặc truy vấn database.

### Luồng xử lý API

```text
HTTP Request
    ↓
Middleware
    ↓
Router
    ↓
API Module / View
    ├── Authentication & Authorization
    ├── Models & Validation
    ├── Business Logic
    ├── Database Query / External Service
    └── Transaction Management
    ↓
Standard Response
```

## 5. Coding Rules

1. **Single Responsibility:** Mỗi file, class và function phải có trách nhiệm rõ ràng.
2. **API Isolation:** Mỗi API phải được tổ chức thành một module nghiệp vụ độc lập.
3. **Thin Router:** Không triển khai business logic trong router.
4. **Model Purity:** Không khai báo helper, validation đầu vào hoặc business logic trong `models.py`.
5. **Pure Validation:** Validator không được truy vấn database hoặc thực hiện side effect.
6. **SQL Separation:** `query.py` chỉ được chứa hằng số câu lệnh SQL, không chứa function xử lý truy vấn.
7. **SQL Security:** Bắt buộc sử dụng parameterized query, không nối chuỗi SQL trực tiếp từ input.
8. **Transaction Management:** View chịu trách nhiệm commit và rollback transaction. Database helper không được tự động commit.
9. **Authentication:** Sử dụng authentication guard dùng chung và khai báo role tường minh.
10. **Error Handling:** Sử dụng `error_response()` tại HTTP boundary, không sử dụng `ValueError` trong source và test.
11. **Response Standardization:** Response phải tuân thủ cấu trúc thống nhất, HTTP Status Code, Business Code và Trace ID.
12. **Type Safety:** Khai báo type hint đầy đủ, tuân thủ Mypy Strict.
13. **Reusability:** Ưu tiên tái sử dụng các thành phần Core, Utils và Service. Không triển khai trùng lặp logic.
14. **Code Quality:** Tuân thủ PEP 8, Ruff và quy chuẩn định dạng source code của dự án.
15. **Documentation:** Function và class cần có docstring mô tả rõ mục đích, trách nhiệm và hành vi.
16. **Testing:** Mỗi API phải có test tương ứng, bao gồm trường hợp thành công, thất bại và trường hợp biên.
17. **Contract First:** Không tự ý tạo API, field, database table, business code hoặc thay đổi nghiệp vụ ngoài requirement, DD và contract đã được xác nhận.
18. **Scope Isolation:** Chỉ thay đổi source code thuộc phạm vi yêu cầu, không tự ý refactor các module không liên quan.



Mục tiêu cốt lõi của kiến trúc là cô lập nghiệp vụ theo từng API, phân tách trách nhiệm đến từng file, tập trung hóa hạ tầng dùng chung và đảm bảo mỗi API có thể được phát triển, kiểm thử, bảo trì và mở rộng độc lập.
