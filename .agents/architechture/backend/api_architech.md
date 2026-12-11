
# KIẾN TRÚC CỦA MỘT API

## I. Mô tả tổng quan

Mỗi API được tổ chức thành một package độc lập, chịu trách nhiệm xử lý một nghiệp vụ cụ thể của hệ thống.

Kiến trúc được thiết kế theo hướng Feature-based Architecture, phân chia rõ ràng trách nhiệm giữa khai báo dữ liệu, kiểm tra dữ liệu, truy vấn database và xử lý nghiệp vụ.

Các API sử dụng chung những phương thức được cung cấp bởi Core, Utils và Service của hệ thống.

## II. Cấu trúc thư mục

```text
api_<id>_<feature_name>/
├── __init__.py
├── models.py
├── validate.py
├── query.py
└── view.py
```

## III. Mô tả các thành phần

### 1. /models.py

Chịu trách nhiệm định nghĩa cấu trúc dữ liệu đầu vào và đầu ra của API thông qua Pydantic.

- Khai báo các đối tượng Request.
- Khai báo các đối tượng Response.
- Khai báo kiểu dữ liệu, giá trị mặc định và các ràng buộc cấu trúc dữ liệu.
- Hỗ trợ ánh xạ dữ liệu từ database sang đối tượng Python.

**Không thực hiện:**

- Truy vấn database.
- Xử lý nghiệp vụ.
- Quản lý transaction.
- Xác thực quyền truy cập tài nguyên.

### 2. /validate.py

Chịu trách nhiệm kiểm tra và chuẩn hóa dữ liệu trước khi thực hiện nghiệp vụ.

- Kiểm tra tính hợp lệ của dữ liệu đầu vào.
- Chuẩn hóa dữ liệu.
- Kiểm tra các điều kiện đầu vào riêng của API.
- Sử dụng các phương thức xác thực và kiểm tra quyền dùng chung khi cần.
- Trả về dữ liệu đã được chuẩn hóa hoặc response lỗi.

**Không thực hiện:**

- Thay đổi dữ liệu trong database.
- Quản lý transaction.
- Thực hiện nghiệp vụ chính của API.

### 3. /query.py

Chịu trách nhiệm định nghĩa các câu lệnh SQL phục vụ nghiệp vụ của API.

- Khai báo các câu lệnh SELECT, INSERT, UPDATE và DELETE.
- Sử dụng named parameters để truyền dữ liệu vào câu lệnh SQL.
- Chỉ truy vấn các trường dữ liệu cần thiết cho nghiệp vụ.
- Đặt tên câu lệnh SQL theo mục đích sử dụng.

**Ví dụ:**

```python
FIND_USER = """
SELECT id, full_name, email
FROM users
WHERE id = :user_id
LIMIT 1
"""
```

**Không thực hiện:**

- Khởi tạo kết nối database.
- Trực tiếp thực thi câu lệnh SQL.
- Commit hoặc rollback transaction.
- Xử lý nghiệp vụ.

### 4. /view.py

Chịu trách nhiệm điều phối toàn bộ quá trình xử lý nghiệp vụ của API.

Đây là thành phần trung tâm của một API, sử dụng các đối tượng và phương thức từ models, validate, query, Core, Utils và Service để hoàn thành nghiệp vụ.

- Tiếp nhận dữ liệu từ Router.
- Kiểm tra và chuẩn hóa dữ liệu thông qua validate.
- Xác thực và kiểm tra quyền người dùng khi nghiệp vụ yêu cầu.
- Sử dụng các câu lệnh SQL được định nghĩa trong query.
- Thực thi truy vấn thông qua Core Database.
- Kiểm tra kết quả truy vấn.
- Thực hiện logic nghiệp vụ.
- Ánh xạ dữ liệu sang đối tượng Response khi cần.
- Quản lý commit và rollback transaction.
- Ghi log lỗi kèm Trace ID.
- Trả về response thông qua Core Responses.

**Input:**

Tùy thuộc vào nghiệp vụ của API:

```python
user_data: BaseModel
authorization: str | None
db: Session
trace_id: str
```

**Output:**

```python
dict[str, Any] | JSONResponse
```

## IV. Các thành phần hỗ trợ bên ngoài API

| Thành phần       | Trách nhiệm                                                                      |
| ------------------ | ---------------------------------------------------------------------------------- |
| api/v1.py          | Khai báo endpoint, HTTP Method, HTTP Status và tiếp nhận request.              |
| core/config.py     | Cung cấp cấu hình hệ thống.                                                   |
| core/middleware.py | Quản lý Trace ID và xử lý exception.                                          |
| core/database.py   | Cung cấp Session và phương thức thực thi SQL.                                |
| core/responses.py  | Chuẩn hóa response.                                                              |
| core/trace.py      | Cung cấp các phương thức quản lý Trace ID.                                  |
| core/security/     | Cung cấp các phương thức bảo mật.                                           |
| utils/             | Cung cấp các phương thức hỗ trợ dùng chung.                                |
| service/           | Cung cấp các dịch vụ dùng chung hoặc tích hợp với hệ thống bên ngoài. |

## V. Luồng hoạt động của một API

```mermaid
flowchart TD
    A[Client Request] --> B[Middleware]
    B --> C[Router]
    C --> D[Request Model]
    D --> E[View]
    E --> F[Validate]
    F --> G{Dữ liệu hợp lệ?}

    G -->|Không| H[Error Response]
    G -->|Có| I[Xử lý nghiệp vụ]

    I --> J[Query]
    J --> K[Core Database]
    K --> L[(PostgreSQL)]
    L --> M[View]

    M --> N{Xử lý thành công?}
    N -->|Không| O[Rollback nếu cần]
    O --> H

    N -->|Có| P[Commit nếu cần]
    P --> Q[Chuẩn hóa dữ liệu đầu ra]
    Q --> R[Success Response]

    H --> S[Client]
    R --> S
```

## VI. Nguyên tắc thiết kế API

1. Mỗi API chịu trách nhiệm xử lý một nghiệp vụ cụ thể.
2. Router chỉ tiếp nhận request, cung cấp dependency và điều hướng đến View.
3. Models chịu trách nhiệm định nghĩa cấu trúc dữ liệu.
4. Validate chịu trách nhiệm kiểm tra và chuẩn hóa dữ liệu.
5. Query chịu trách nhiệm định nghĩa các câu lệnh SQL.
6. View chịu trách nhiệm điều phối nghiệp vụ và quản lý transaction.
7. Sử dụng Core để đảm bảo tính nhất quán giữa các API.
8. Sử dụng Utils và Service để tái sử dụng các chức năng dùng chung.
9. Không khởi tạo Engine hoặc Session riêng bên trong API.
10. Không nối trực tiếp dữ liệu không tin cậy vào câu lệnh SQL.
11. Không trả thông tin lỗi nội bộ hoặc dữ liệu nhạy cảm về Client.
12. Response phải tuân thủ cấu trúc phản hồi chuẩn của hệ thống.
13. Mỗi request phải có Trace ID để phục vụ quá trình truy vết.
14. Mỗi API cần có bộ kiểm thử tương ứng với nghiệp vụ.

## VII. Mục tiêu kiến trúc

- Separation of Concerns: Phân tách rõ ràng trách nhiệm.
- Maintainability: Dễ dàng bảo trì và sửa đổi.
- Scalability: Dễ dàng mở rộng số lượng API.
- Reusability: Tái sử dụng các thành phần dùng chung.
- Testability: Dễ dàng kiểm thử từng thành phần.
- Security: Chuẩn hóa các cơ chế bảo mật.
- Traceability: Hỗ trợ truy vết trong quá trình vận hành.
- Consistency: Đảm bảo tính nhất quán của mã nguồn.
- AI-friendly: Giúp AI Agent xác định chính xác phạm vi, trách nhiệm và quy tắc khi phát triển API.
