
# THIẾT KẾ KIẾN TRÚC BACKEND

## I. Kiến trúc tổng quan

### 1. Công nghệ sử dụng

| Công nghệ | Vai trò                                    |
| ----------- | ------------------------------------------- |
| Python      | Ngôn ngữ lập trình.                     |
| FastAPI     | Xây dựng REST API.                        |
| PostgreSQL  | Quản lý cơ sở dữ liệu.                |
| SQLAlchemy  | Quản lý kết nối và truy vấn database. |
| Pydantic    | Định nghĩa và kiểm tra dữ liệu.      |
| Uvicorn     | ASGI Server.                                |
| PyJWT       | Tạo và xác minh JWT.                     |
| Argon2id    | Băm mật khẩu.                            |
| Pytest      | Kiểm thử.                                 |
| Ruff, Mypy  | Kiểm soát chất lượng mã nguồn.       |
| Docker      | Đóng gói và triển khai.                |
| uv          | Quản lý môi trường và thư viện.     |

### 2. Mô hình kiến trúc

Sử dụng Modular Monolith kết hợp Feature-based Architecture
và Separation of Concerns.

- Phân chia hệ thống thành các module nghiệp vụ.
- Mỗi API được tổ chức thành một package riêng.
- Sử dụng chung các thành phần Core, Utils và Service.
- Phân tách rõ ràng trách nhiệm giữa các thành phần.
- Không phụ thuộc vào nghiệp vụ của một dự án cụ thể.

### 3. Cấu trúc thư mục

```text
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
│   ├── modules/
│   │   └── <module_name>/
│   │       └── api_<id>_<feature_name>/
│   ├── utils/
│   └── service/
├── tests/
├── docs/
├── scripts/
├── .env.example
├── .gitignore
├── .dockerignore
├── Dockerfile
├── README.md
├── pyproject.toml
└── uv.lock
```

## II. Các thành phần trong Backend

### 1. /app/main.py

Điểm khởi tạo ứng dụng, chịu trách nhiệm đăng ký Router,
Middleware, Exception Handler, Dependency và quản lý vòng đời
ứng dụng.

Không xử lý nghiệp vụ.

### 2. /app/api

Chịu trách nhiệm khai báo endpoint, HTTP Method, HTTP Status,
tiếp nhận request, cung cấp Dependency và điều hướng đến View.

Không trực tiếp xử lý nghiệp vụ hoặc truy vấn database.

### 3. /app/core

Chứa các thành phần nền tảng được sử dụng xuyên suốt hệ thống.

| Thành phần  | Trách nhiệm                                |
| ------------- | -------------------------------------------- |
| constants.py  | Khai báo hằng số dùng chung.             |
| config.py     | Nạp, chuẩn hóa và quản lý cấu hình.  |
| database.py   | Quản lý Engine, Session và thực thi SQL. |
| middleware.py | Xử lý request, response và exception.     |
| responses.py  | Chuẩn hóa response.                        |
| trace.py      | Quản lý Trace ID.                          |
| security/     | Cung cấp các phương thức bảo mật.     |

Core không chứa logic nghiệp vụ và không phụ thuộc vào
Modules, Utils hoặc Service.

### 4. /app/modules

Chứa các API được phân loại theo nhóm chức năng, nghiệp vụ
hoặc nhóm người dùng của từng dự án.

Cấu trúc của một API:

```text
api_<id>_<feature_name>/
├── __init__.py
├── models.py
├── validate.py
├── query.py
└── view.py
```

| Thành phần | Trách nhiệm                                       |
| ------------ | --------------------------------------------------- |
| models.py    | Định nghĩa cấu trúc dữ liệu.                 |
| validate.py  | Kiểm tra và chuẩn hóa dữ liệu.                |
| query.py     | Định nghĩa câu lệnh SQL.                       |
| view.py      | Điều phối nghiệp vụ và quản lý transaction. |

Yêu cầu đọc thêm
[API Architecture](.agents/architechture/backend/api_architech.md)
để hiểu rõ kiến trúc của mỗi API.

### 5. /app/utils

Chứa các phương thức hỗ trợ có khả năng tái sử dụng giữa
nhiều module, bao gồm chuẩn hóa dữ liệu, chuyển đổi dữ liệu,
hỗ trợ xác thực và kiểm tra quyền.

Không xử lý nghiệp vụ riêng hoặc quản lý transaction.

### 6. /app/service

Chứa các thành phần tích hợp với dịch vụ bên ngoài.

- Quản lý client và kết nối.
- Chuẩn hóa phương thức giao tiếp.
- Xử lý dữ liệu và lỗi tích hợp.
- Cung cấp interface cho các module sử dụng.

Không cố định dịch vụ hoặc nhà cung cấp trong kiến trúc nền tảng.

### 7. /tests

Chứa các bộ kiểm thử Core, Modules, Utils và Service.
Cấu trúc kiểm thử tương ứng với cấu trúc mã nguồn.

### 8. /docs

Chứa tài liệu kiến trúc, thiết kế API, database,
Business Code, triển khai và kiểm thử.

### 9. /scripts

Chứa các chương trình hỗ trợ phát triển, quản trị,
khởi tạo dữ liệu và vận hành hệ thống.

## III. Mối quan hệ giữa các thành phần

```mermaid
flowchart TD
    CLIENT[Client] --> MIDDLEWARE[Middleware]
    MIDDLEWARE --> ROUTER[Router]
    ROUTER --> MODULE[Module API]

    MODULE --> CORE[Core]
    MODULE --> UTILS[Utils]
    MODULE --> SERVICE[Service]

    UTILS --> CORE
    SERVICE --> CORE

    CORE --> DB[(PostgreSQL)]
    SERVICE --> EXTERNAL[External Services]
```

## IV. Nguyên tắc phát triển

1. Tuân thủ phạm vi và trách nhiệm của từng thành phần.
2. Không đưa logic nghiệp vụ vào Core.
3. Không tạo dependency vòng tròn.
4. Không triển khai lại các chức năng dùng chung đã tồn tại.
5. Quản lý cấu hình tập trung thông qua Settings.
6. Không hardcode thông tin nhạy cảm hoặc cấu hình môi trường.
7. Sử dụng Session theo request và bind parameters khi truy vấn.
8. View chịu trách nhiệm commit và rollback transaction.
9. API JSON thông thường phải sử dụng response chuẩn.
10. Kiểm tra dữ liệu, xác thực và phân quyền theo nghiệp vụ.
11. Sử dụng Trace ID để truy vết request và lỗi.
12. Không để lộ thông tin nhạy cảm trong response hoặc log.
13. Mỗi API phải có tài liệu và kiểm thử tương ứng.
14. Không thay đổi mã nguồn ngoài phạm vi nhiệm vụ.
15. Không đưa các thành phần đặc thù dự án vào bộ khung.

## V. Kiểm soát chất lượng

```bash
uv sync --locked
uv run ruff check .
uv run ruff format --check .
uv run mypy app
uv run pytest
```

Mã nguồn phải vượt qua các bước kiểm tra trước khi triển khai.

## VI. Phạm vi tái sử dụng

| Thành phần                             | Phạm vi                             |
| ---------------------------------------- | ------------------------------------ |
| Kiến trúc, Core, quy tắc phát triển | Dùng chung giữa các dự án.      |
| Cấu hình, Utils, Service               | Điều chỉnh theo nhu cầu.         |
| Modules, API Contract, Database Schema   | Thiết kế riêng cho từng dự án. |

Mục tiêu: xây dựng Backend có tính nhất quán, bảo mật,
dễ bảo trì, mở rộng, kiểm thử và tái sử dụng; đồng thời
chuẩn hóa context phục vụ quá trình phát triển bằng AI Agen

# THIẾT KẾ KIẾN TRÚC BACKEND

## I. Kiến trúc tổng quan

### 1. Công nghệ sử dụng

| Công nghệ | Vai trò                                                     |
| ----------- | ------------------------------------------------------------ |
| Python      | Ngôn ngữ lập trình chính.                               |
| FastAPI     | Framework xây dựng REST API.                               |
| PostgreSQL  | Hệ quản trị cơ sở dữ liệu.                            |
| SQLAlchemy  | Quản lý kết nối, Session, transaction và thực thi SQL. |
| Pydantic    | Định nghĩa, kiểm tra và chuẩn hóa dữ liệu.          |
| Uvicorn     | ASGI Server phục vụ vận hành ứng dụng.                 |
| PyJWT       | Khởi tạo và xác minh JWT.                                |
| Argon2id    | Băm và xác minh mật khẩu.                               |
| Pytest      | Kiểm thử hệ thống.                                       |
| Ruff        | Kiểm tra và chuẩn hóa mã nguồn.                        |
| Mypy        | Kiểm tra kiểu dữ liệu tĩnh.                             |
| Docker      | Đóng gói và triển khai ứng dụng.                      |
| uv          | Quản lý môi trường và thư viện Python.               |

### 2. Mô hình kiến trúc

Backend được thiết kế theo hướng Modular Monolith kết hợp
Feature-based Architecture và Separation of Concerns.

- Toàn bộ Backend được tổ chức thành một ứng dụng thống nhất.
- Các nghiệp vụ được phân chia thành những module riêng biệt.
- Mỗi API được tổ chức thành một package nghiệp vụ.
- Các module sử dụng chung Core, Utils và Service.
- Phân tách trách nhiệm giữa tiếp nhận request, kiểm tra dữ liệu,
  xử lý nghiệp vụ, truy vấn database và trả về response.
- Kiến trúc nền tảng không phụ thuộc vào nghiệp vụ của bất kỳ
  dự án cụ thể nào.

### 3. Cấu trúc thư mục

```text
backend/
├── app/
│   ├── __init__.py
│   ├── main.py
│   ├── api/
│   │   ├── __init__.py
│   │   └── v1.py
│   ├── core/
│   │   ├── __init__.py
│   │   ├── constants.py
│   │   ├── config.py
│   │   ├── database.py
│   │   ├── middleware.py
│   │   ├── responses.py
│   │   ├── trace.py
│   │   └── security/
│   │       ├── __init__.py
│   │       ├── access_token.py
│   │       ├── refresh_token.py
│   │       └── password.py
│   ├── modules/
│   │   ├── shared/
│   │   └── <module_name>/
│   │       └── api_<id>_<feature_name>/
│   │           ├── __init__.py
│   │           ├── models.py
│   │           ├── validate.py
│   │           ├── query.py
│   │           └── view.py
│   ├── utils/
│   │   └── __init__.py
│   └── service/
│       └── <service_name>/
├── tests/
├── docs/
├── scripts/
├── .env.example
├── .gitignore
├── .dockerignore
├── Dockerfile
├── README.md
├── pyproject.toml
└── uv.lock
```

Tên và số lượng module nghiệp vụ, dịch vụ tích hợp được xác định
theo yêu cầu của từng dự án.

Các thành phần không cần thiết có thể được lược bỏ.

## II. Các thành phần trong Backend

### 1. /app/main.py

Là điểm khởi tạo và lắp ráp các thành phần của ứng dụng
(Composition Root).

**Trách nhiệm:**

- Khởi tạo ứng dụng FastAPI.
- Nạp cấu hình hệ thống.
- Thiết lập Database Dependency.
- Đăng ký Middleware và Exception Handler.
- Đăng ký Router.
- Quản lý vòng đời ứng dụng.
- Cung cấp các endpoint kiểm tra trạng thái hệ thống.
- Cấu hình OpenAPI, Swagger và ReDoc.

**Không thực hiện:**

- Xử lý nghiệp vụ.
- Định nghĩa các câu lệnh SQL nghiệp vụ.
- Triển khai các chức năng đã được cung cấp bởi thành phần khác.

### 2. /app/api

Chứa các Router chịu trách nhiệm định nghĩa và điều hướng
các endpoint của hệ thống.

**Trách nhiệm:**

- Khai báo đường dẫn và phiên bản API.
- Khai báo HTTP Method và HTTP Status Code.
- Tiếp nhận Request Body, Query Parameters, Path Parameters
  và Headers.
- Khai báo cấu trúc Request và Response.
- Cung cấp các Dependency cần thiết.
- Chuyển request đến View tương ứng.

**Không thực hiện:**

- Xử lý logic nghiệp vụ.
- Trực tiếp truy vấn database nghiệp vụ.
- Quản lý transaction nghiệp vụ.
- Triển khai lại các phương thức bảo mật.

### 3. /app/core

Chứa các thành phần nền tảng, cung cấp những cơ chế và phương
thức được sử dụng xuyên suốt quá trình vận hành Backend.

| Thành phần  | Trách nhiệm                                                                |
| ------------- | ---------------------------------------------------------------------------- |
| constants.py  | Khai báo các hằng số dùng chung.                                        |
| config.py     | Nạp, kiểm tra, chuẩn hóa và đóng gói cấu hình hệ thống.          |
| database.py   | Quản lý Engine, Session và cung cấp phương thức thực thi SQL.        |
| middleware.py | Xử lý các công việc dùng chung trong vòng đời request và response. |
| responses.py  | Chuẩn hóa cấu trúc phản hồi của API.                                  |
| trace.py      | Khởi tạo, quản lý và truy xuất Trace ID.                               |
| security/     | Cung cấp các phương thức bảo mật dùng chung.                         |

Các thành phần trong security/:

| Thành phần     | Trách nhiệm                                                      |
| ---------------- | ------------------------------------------------------------------ |
| access_token.py  | Khởi tạo và xác minh JWT access token.                         |
| refresh_token.py | Khởi tạo, băm và xác minh refresh token.                      |
| password.py      | Băm, xác minh và kiểm tra nhu cầu nâng cấp hash mật khẩu. |

**Nguyên tắc:**

- Không chứa logic nghiệp vụ đặc thù.
- Không phụ thuộc vào Modules, Utils hoặc Service.
- Không hardcode thông tin kết nối và thông tin xác thực.
- Không triển khai trùng lặp các chức năng nền tảng.
- Cấu hình đặc thù của từng dự án phải được quản lý thông qua
  Settings.
- Các khóa bảo mật và thông tin nhạy cảm phải được cung cấp
  thông qua nguồn cấu hình an toàn.

Yêu cầu đọc thêm tài liệu Core Architecture để hiểu rõ chức năng
và nguyên tắc sử dụng của từng thành phần.

### 4. /app/modules

Chứa toàn bộ các module nghiệp vụ của hệ thống.

Các module được phân loại theo nhóm chức năng, phạm vi nghiệp vụ
hoặc nhóm người dùng tùy thuộc vào yêu cầu của từng dự án.

Không cố định tên, số lượng hoặc phạm vi của module nghiệp vụ
trong kiến trúc nền tảng.

Mỗi API được tổ chức thành một package:

```text
api_<id>_<feature_name>/
├── __init__.py
├── models.py
├── validate.py
├── query.py
└── view.py
```

| Thành phần | Trách nhiệm                                               |
| ------------ | ----------------------------------------------------------- |
| models.py    | Định nghĩa cấu trúc dữ liệu đầu vào và đầu ra. |
| validate.py  | Kiểm tra và chuẩn hóa dữ liệu.                        |
| query.py     | Định nghĩa các câu lệnh SQL phục vụ nghiệp vụ.    |
| view.py      | Điều phối nghiệp vụ và quản lý transaction.         |

**Nguyên tắc:**

- Mỗi API chịu trách nhiệm cho một nghiệp vụ xác định.
- Sử dụng các phương thức được cung cấp bởi Core, Utils
  và Service.
- Hạn chế phụ thuộc trực tiếp giữa các package API.
- Các nghiệp vụ dùng chung phải được tổ chức thành thành phần
  tái sử dụng có trách nhiệm rõ ràng.
- View chịu trách nhiệm điều phối nghiệp vụ và quản lý
  transaction của API.
- Có thể lược bỏ các file không cần thiết tùy theo nghiệp vụ.

Yêu cầu đọc thêm
[API Architecture](.agents/architechture/backend/api_architech.md)
để hiểu rõ cấu trúc và nguyên tắc thiết kế của mỗi API.

### 5. /app/utils

Chứa các phương thức hỗ trợ có khả năng tái sử dụng giữa
nhiều API hoặc module.

**Trách nhiệm:**

- Kiểm tra và chuẩn hóa dữ liệu dùng chung.
- Chuyển đổi và ánh xạ dữ liệu.
- Hỗ trợ xác thực và kiểm tra quyền.
- Hỗ trợ xử lý token.
- Cung cấp các phương thức hỗ trợ phát triển nghiệp vụ.

**Không thực hiện:**

- Quản lý kết nối database.
- Quản lý transaction.
- Quản lý cấu hình hệ thống.
- Điều phối toàn bộ nghiệp vụ của một API.
- Trực tiếp tích hợp dịch vụ bên ngoài.
- Phụ thuộc vào một package API cụ thể.

Utils được phép sử dụng các phương thức do Core cung cấp.

### 6. /app/service

Chứa các thành phần tích hợp và giao tiếp với những dịch vụ
bên ngoài Backend.

Các dịch vụ được khởi tạo theo nhu cầu của từng dự án.

Ví dụ:

| Service         | Trách nhiệm                                              |
| --------------- | ---------------------------------------------------------- |
| ai/             | Tích hợp dịch vụ hoặc mô hình AI.                   |
| email/          | Tích hợp dịch vụ gửi email.                           |
| object_storage/ | Tích hợp dịch vụ lưu trữ đối tượng và tệp tin. |
| notification/   | Tích hợp dịch vụ gửi thông báo.                     |
| payment/        | Tích hợp dịch vụ thanh toán.                          |
| external_api/   | Tích hợp API của hệ thống bên ngoài.                |

**Trách nhiệm:**

- Khởi tạo và cấu hình client.
- Chuẩn hóa phương thức giao tiếp với dịch vụ bên ngoài.
- Kiểm tra và chuyển đổi dữ liệu gửi đi, nhận về.
- Quản lý timeout và retry khi phù hợp.
- Xử lý lỗi liên quan đến dịch vụ tích hợp.
- Cung cấp interface thống nhất cho Modules.
- Quản lý tài nguyên kết nối đến dịch vụ bên ngoài.

**Nguyên tắc:**

- Không cố định nhà cung cấp dịch vụ.
- Không chứa logic nghiệp vụ riêng của một API.
- Không phụ thuộc vào Modules.
- Không để chi tiết triển khai của nhà cung cấp ảnh hưởng
  trực tiếp đến logic nghiệp vụ.
- Chỉ thực hiện retry khi thao tác cho phép thử lại an toàn.

### 7. /tests

Chứa toàn bộ các thành phần phục vụ kiểm thử hệ thống.

```text
tests/
├── core/
├── modules/
├── utils/
├── service/
└── conftest.py
```

**Phạm vi kiểm thử:**

- Unit Test.
- Integration Test.
- API Test.
- Security Test.
- Kiểm thử dữ liệu không hợp lệ.
- Kiểm thử các trường hợp thành công và thất bại.
- Kiểm thử các trường hợp biên.
- Kiểm thử transaction và xử lý lỗi.

**Nguyên tắc:**

- Cấu trúc kiểm thử tương ứng với cấu trúc mã nguồn.
- Mỗi API phải có bộ kiểm thử phù hợp với nghiệp vụ.
- Không sử dụng database production để thực hiện kiểm thử.
- Các dependency bên ngoài phải có khả năng thay thế trong
  môi trường kiểm thử.
- Không sử dụng dữ liệu xác thực production trong test.

### 8. /docs

Chứa các tài liệu thiết kế và mô tả kỹ thuật của hệ thống.

**Nội dung:**

- Architecture Design.
- Detailed Design.
- API Contract.
- Business Code.
- Database Design.
- Data Mapping.
- Security Design.
- Deployment Guide.
- Testing Report.

**Nguyên tắc:**

- Tài liệu phải đồng bộ với mã nguồn và yêu cầu nghiệp vụ.
- Phân biệt nội dung đã triển khai và nội dung dự kiến triển khai.
- Không mô tả các chức năng không tồn tại như chức năng đã
  hoàn thành.
- Không lưu trữ thông tin nhạy cảm trong tài liệu.

### 9. /scripts

Chứa các chương trình hỗ trợ quá trình phát triển, quản trị
và vận hành hệ thống.

**Trách nhiệm:**

- Khởi tạo dữ liệu.
- Khởi tạo tài khoản quản trị khi cần.
- Hỗ trợ database migration.
- Hỗ trợ kiểm tra và bảo trì hệ thống.
- Tự động hóa các tác vụ vận hành.

Các script hoạt động độc lập với luồng xử lý request của API.

Các script có khả năng thay đổi dữ liệu phải xác định rõ
môi trường và phạm vi dữ liệu trước khi thực thi.

## III. Mối quan hệ giữa các thành phần

### 1. Luồng xử lý request

```mermaid
flowchart TD
    CLIENT[Client] --> MIDDLEWARE[Middleware]
    MIDDLEWARE --> ROUTER[Router]
    ROUTER --> VIEW[API View]

    VIEW --> VALIDATE[Validate]
    VALIDATE --> RESULT{Valid?}

    RESULT -->|No| ERROR[Error Response]
    RESULT -->|Yes| LOGIC[Business Logic]

    LOGIC --> QUERY[SQL Query]
    QUERY --> DATABASE[Core Database]
    DATABASE <--> DB[(PostgreSQL)]

    LOGIC --> SERVICE[External Service]
    SERVICE <--> EXTERNAL[External System]

    LOGIC --> RESPONSE[Response Builder]
    RESPONSE --> CLIENT
    ERROR --> CLIENT
```

Việc truy vấn database hoặc gọi Service chỉ được thực hiện
khi nghiệp vụ yêu cầu.

### 2. Quan hệ phụ thuộc

```mermaid
flowchart TD
    MAIN[Main] --> API[API Router]
    MAIN --> CORE[Core]
    API --> MODULES[Modules]
    API --> CORE

    MODULES --> CORE
    MODULES --> UTILS[Utils]
    MODULES --> SERVICE[Service]

    UTILS --> CORE
    SERVICE --> CORE

    CORE --> DB[(Database)]
    SERVICE --> EXTERNAL[External Services]
```

### 3. Quy tắc phụ thuộc

| Thành phần | Được phép phụ thuộc vào                                          |
| ------------ | ----------------------------------------------------------------------- |
| Main         | API, Core và các thành phần cần thiết để khởi tạo ứng dụng. |
| API          | Modules, Core.                                                          |
| Modules      | Core, Utils, Service và thành phần nghiệp vụ dùng chung.          |
| Utils        | Core.                                                                   |
| Service      | Core và thư viện tích hợp bên ngoài.                             |
| Core         | Thư viện nền tảng và cấu hình hệ thống.                        |

Không tạo dependency vòng tròn giữa các thành phần.

Core không được phụ thuộc ngược vào các tầng sử dụng Core.

## IV. Các quy tắc vận hành

### 1. Configuration

- Mọi cấu hình hệ thống được quản lý thông qua Settings.
- Constants chỉ chứa các giá trị cố định, không nhạy cảm.
- Cấu hình môi trường phải được cung cấp từ nguồn phù hợp,
  chẳng hạn biến môi trường hoặc Secret Manager.
- Không hardcode credential, token, private key hoặc URL
  chứa thông tin xác thực.
- Kiểm tra cấu hình bắt buộc trước khi hệ thống phục vụ request.
- Phân biệt môi trường development, testing và production.

### 2. Database

- Sử dụng Engine và Session Factory dùng chung trong mỗi
  tiến trình ứng dụng.
- Mỗi request sử dụng Session riêng khi cần truy cập database.
- Không khởi tạo Engine bên trong API nghiệp vụ.
- Session phải được đóng sau khi hoàn thành sử dụng.
- Sử dụng bind parameters khi thực thi SQL.
- Không nối trực tiếp dữ liệu không tin cậy vào câu lệnh SQL.
- View sở hữu transaction nghiệp vụ.
- Commit khi nghiệp vụ thay đổi dữ liệu hoàn thành thành công.
- Rollback khi transaction thất bại.
- Các thao tác cần tính nguyên tử phải được thực hiện trong
  cùng một transaction.
- Mọi thay đổi cấu trúc database phải được quản lý bằng
  migration có phiên bản.

### 3. Response

Mọi REST API trả dữ liệu JSON thông thường phải sử dụng
cấu trúc phản hồi thống nhất.

```json
{
    "success": true,
    "businessCode": "RESOURCE_RETRIEVED",
    "message": "Request completed successfully.",
    "data": null,
    "meta": {},
    "traceId": "request-trace-id"
}
```

| Thuộc tính | Trách nhiệm                     |
| ------------ | --------------------------------- |
| success      | Trạng thái xử lý nghiệp vụ. |
| businessCode | Mã kết quả nghiệp vụ.        |
| message      | Thông báo phản hồi.           |
| data         | Dữ liệu trả về.               |
| meta         | Thông tin bổ sung.              |
| traceId      | Định danh truy vết request.    |

**Nguyên tắc:**

- Sử dụng HTTP Status Code phù hợp với kết quả xử lý.
- Business Code phải được định nghĩa và quản lý thống nhất.
- Không trả stack trace hoặc lỗi database trực tiếp về Client.
- Không để lộ thông tin nhạy cảm trong response.
- Response lỗi phải có thông báo an toàn.
- Các endpoint đặc biệt như file download, streaming hoặc
  HTTP 204 được phép sử dụng cấu trúc phản hồi riêng theo
  API Contract.

### 4. Security

- Xác thực và kiểm tra quyền đối với các API được bảo vệ.
- Không tin cậy dữ liệu đầu vào từ Client.
- Sử dụng thuật toán mật mã đã được kiểm chứng.
- Không tự triển khai thuật toán mật mã.
- Băm mật khẩu trước khi lưu trữ.
- Không lưu mật khẩu dưới dạng plaintext.
- Không lưu refresh token gốc trong database.
- Kiểm tra chữ ký, thời hạn, issuer và audience của JWT.
- Quản lý vòng đời, thời hạn và trạng thái thu hồi token.
- Áp dụng giới hạn tài nguyên và rate limiting phù hợp.
- Không ghi thông tin xác thực hoặc dữ liệu nhạy cảm vào log.
- Áp dụng nguyên tắc Least Privilege.
- Kiểm tra quyền truy cập đối với từng tài nguyên nghiệp vụ,
  không chỉ kiểm tra role.

### 5. Logging và Traceability

- Mỗi HTTP request phải có Trace ID.
- Trace ID phải được duy trì xuyên suốt quá trình xử lý request.
- Log lỗi phải chứa Trace ID tương ứng khi có request context.
- Không ghi mật khẩu, token, credential hoặc secret vào log.
- Phân biệt mức độ log phù hợp với từng sự kiện.
- Log phải hỗ trợ quá trình truy vết và điều tra sự cố.

### 6. Application Lifecycle

- Kiểm tra cấu hình trước khi phục vụ request.
- Khởi tạo tài nguyên dùng chung khi cần.
- Giải phóng tài nguyên khi ứng dụng dừng hoạt động.
- Cung cấp Liveness Endpoint để kiểm tra trạng thái ứng dụng.
- Cung cấp Readiness Endpoint để kiểm tra khả năng phục vụ
  request và các dependency thiết yếu.
- Không đánh dấu ứng dụng sẵn sàng nếu dependency bắt buộc
  chưa thể hoạt động.

## V. Quy tắc phát triển

1. Mỗi thành phần phải có phạm vi và trách nhiệm rõ ràng.
2. Mỗi API phải tuân thủ kiến trúc API đã được định nghĩa.
3. Không triển khai lại các chức năng đã có trong Core,
   Utils hoặc Service.
4. Không tạo dependency vòng tròn.
5. Không đưa logic nghiệp vụ đặc thù vào Core.
6. Không thay đổi API Contract ngoài phạm vi yêu cầu.
7. Không tạo abstraction hoặc dependency không cần thiết.
8. Ưu tiên tái sử dụng mã nguồn hiện có.
9. Mỗi thay đổi phải có kiểm thử tương ứng.
10. Cập nhật tài liệu khi thay đổi kiến trúc hoặc API Contract.
11. Không thay đổi các thành phần ngoài phạm vi nhiệm vụ
    nếu không có lý do kỹ thuật rõ ràng.
12. Không hardcode các giá trị đặc thù của dự án vào
    thành phần nền tảng.
13. Mã nguồn phải có type hint phù hợp.
14. Mã nguồn phải vượt qua các bước kiểm tra chất lượng
    trước khi triển khai.

## VI. Kiểm soát chất lượng mã nguồn

Các bước kiểm tra:

```bash
uv sync --locked

uv run ruff check .
uv run ruff format --check .
uv run mypy app
uv run pytest
```

| Công cụ   | Mục đích                                   |
| ----------- | --------------------------------------------- |
| Ruff Check  | Kiểm tra chất lượng mã nguồn.           |
| Ruff Format | Kiểm tra định dạng mã nguồn.            |
| Mypy        | Kiểm tra kiểu dữ liệu tĩnh.              |
| Pytest      | Kiểm tra tính đúng đắn của hệ thống. |

Không triển khai phiên bản có lỗi kiểm thử hoặc lỗi kiểm tra
chất lượng chưa được xử lý.

## VII. Phạm vi tùy chỉnh theo dự án

### 1. Thành phần nền tảng

Các thành phần được chuẩn hóa và tái sử dụng giữa các dự án:

- Mô hình kiến trúc.
- Cấu trúc thư mục.
- Kiến trúc API.
- Core.
- Quy tắc phụ thuộc.
- Cơ chế quản lý cấu hình.
- Cơ chế quản lý database.
- Cấu trúc response.
- Cơ chế bảo mật.
- Cơ chế kiểm thử.
- Quy tắc kiểm soát chất lượng.

### 2. Thành phần có thể cấu hình

Các thành phần được điều chỉnh theo yêu cầu vận hành:

- Thông tin ứng dụng.
- Cấu hình database.
- Cấu hình connection pool.
- Cấu hình bảo mật.
- Thời hạn token.
- Cấu hình CORS.
- Cấu hình logging.
- Cấu hình triển khai.
- Cấu hình dịch vụ bên ngoài.

### 3. Thành phần đặc thù dự án

Các thành phần phải được thiết kế riêng cho từng dự án:

- Module nghiệp vụ.
- Nhóm người dùng và phân quyền.
- Database Schema.
- API Contract.
- Business Code.
- Logic nghiệp vụ.
- Dịch vụ tích hợp.
- Chính sách bảo mật nghiệp vụ.
- Các trường hợp kiểm thử nghiệp vụ.

Không đưa các thành phần đặc thù dự án vào kiến trúc
nền tảng nếu không có khả năng tái sử dụng thực tế.

## VIII. Mục tiêu thiết kế

| Mục tiêu             | Ý nghĩa                                                             |
| ---------------------- | --------------------------------------------------------------------- |
| Modularity             | Module hóa hệ thống.                                               |
| Separation of Concerns | Phân tách trách nhiệm.                                            |
| Loose Coupling         | Giảm phụ thuộc giữa các thành phần.                            |
| High Cohesion          | Tập trung các chức năng có cùng trách nhiệm.                  |
| Reusability            | Tái sử dụng mã nguồn.                                            |
| Maintainability        | Đơn giản hóa quá trình bảo trì.                               |
| Extensibility          | Hỗ trợ mở rộng chức năng.                                       |
| Scalability            | Hỗ trợ mở rộng khả năng phục vụ.                              |
| Testability            | Tăng khả năng kiểm thử.                                          |
| Security               | Hạn chế rủi ro bảo mật.                                          |
| Traceability           | Hỗ trợ truy vết và điều tra sự cố.                            |
| Consistency            | Đảm bảo tính nhất quán.                                         |
| Portability            | Tăng khả năng tái sử dụng giữa các dự án.                   |
| AI-friendly            | Chuẩn hóa context và quy tắc để AI Agent tham gia phát triển. |

# THIẾT KẾ KIẾN TRÚC DỰ ÁN BACKEND

## I. Kiến trúc tổng quan dự án

### 1. Công nghệ sử dụng

| Công nghệ | Vai trò                                                     |
| ----------- | ------------------------------------------------------------ |
| Python      | Ngôn ngữ lập trình chính.                               |
| FastAPI     | Framework xây dựng REST API.                               |
| PostgreSQL  | Hệ quản trị cơ sở dữ liệu.                            |
| SQLAlchemy  | Quản lý kết nối, Session, transaction và thực thi SQL. |
| Pydantic    | Khai báo, kiểm tra và chuẩn hóa cấu trúc dữ liệu.   |
| Uvicorn     | ASGI Server phục vụ quá trình vận hành ứng dụng.     |
| PyJWT       | Khởi tạo và xác minh JWT.                                |
| Argon2id    | Băm và xác minh mật khẩu.                               |
| Pytest      | Kiểm thử hệ thống.                                       |
| Ruff        | Kiểm tra và chuẩn hóa mã nguồn.                        |
| Mypy        | Kiểm tra kiểu dữ liệu tĩnh.                             |
| Docker      | Đóng gói và triển khai ứng dụng.                      |
| UV          | Quản lý môi trường và thư viện Python.               |

### 2. Mô hình kiến trúc

Dự án được thiết kế theo hướng Modular Monolith kết hợp Feature-based Architecture và Separation of Concerns.

- Toàn bộ Backend được tổ chức thành một ứng dụng thống nhất.
- Các nghiệp vụ được phân chia thành những module độc lập.
- Mỗi API được tổ chức thành một package riêng biệt.
- Các module sử dụng chung nền tảng Core, Utils và Service.
- Phân tách rõ ràng trách nhiệm giữa tiếp nhận request, kiểm tra dữ liệu, xử lý nghiệp vụ, truy vấn database và trả về response.

### 3. Cấu trúc thư mục

```text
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
│   │   └── security/
│   ├── modules/
│   │   ├── guest/
│   │   ├── sale/
│   │   ├── engineer/
│   │   ├── admin/
│   ├── utils/
│   └── service/
│       ├── ai/
│       ├── email/
│       └── object_storage/
├── tests/
├── docs/
├── scripts/
├── Dockerfile
├── pyproject.toml
└── uv.lock
```

## II. Các thành phần trong Backend

### 1. /app/main.py

Là điểm khởi tạo và lắp ráp các thành phần của ứng dụng Backend (Composition Root).

- Khởi tạo ứng dụng FastAPI.
- Thiết lập cấu hình hệ thống.
- Thiết lập Database Dependency.
- Đăng ký Middleware.
- Đăng ký Exception Handler.
- Đăng ký Router.
- Khởi tạo các API phục vụ kiểm tra trạng thái hệ thống.
- Cấu hình tài liệu OpenAPI, Swagger và ReDoc.

Không trực tiếp xử lý các nghiệp vụ của hệ thống.

### 2. /app/api

Chứa các Router chịu trách nhiệm định nghĩa và điều hướng các endpoint của hệ thống.

- Khai báo đường dẫn API.
- Khai báo HTTP Method.
- Khai báo HTTP Status Code.
- Tiếp nhận Request Body, Query Parameters, Path Parameters và Headers.
- Cung cấp các Dependency cần thiết.
- Chuyển dữ liệu đến View của API tương ứng.

Router không chịu trách nhiệm trực tiếp xử lý logic nghiệp vụ.

### 3. /app/core

Chứa các thành phần nền tảng của Backend, cung cấp các cơ chế và phương thức được sử dụng xuyên suốt quá trình phát triển và vận hành hệ thống.

Các trách nhiệm chính:

- Quản lý hằng số và cấu hình hệ thống.
- Quản lý kết nối và Session database.
- Cung cấp các phương thức thực thi SQL.
- Chuẩn hóa cấu trúc response.
- Quản lý Middleware và Exception Handler.
- Quản lý Trace ID.
- Cung cấp các cơ chế bảo mật.
- Khởi tạo và xác minh Access Token.
- Khởi tạo và xác minh Refresh Token.
- Băm và xác minh mật khẩu.

Core không chứa logic nghiệp vụ riêng của các module.

### 4. /app/modules

Chứa các module nghiệp vụ của hệ thống. Các API được phân loại theo nhóm người dùng hoặc phạm vi sử dụng.

| Module  | Trách nhiệm                                                 |
| ------- | ------------------------------------------------------------- |
| guest   | Các nghiệp vụ dành cho khách và xác thực tài khoản. |
| student | Các nghiệp vụ dành cho học viên.                        |
| mentor  | Các nghiệp vụ dành cho người hướng dẫn.              |
| admin   | Các nghiệp vụ quản trị hệ thốn                         |
|         |                                                               |

Mỗi API được tổ chức thành một package riêng biệt:

```text
api_<id>_<feature_name>/
├── __init__.py
├── models.py
├── validate.py
├── query.py
└── view.py
```

Các API sử dụng những phương thức được cung cấp bởi Core, Utils và Service để thực hiện nghiệp vụ.

View chịu trách nhiệm điều phối nghiệp vụ và quản lý transaction của API.

Các API có thể lược bỏ những thành phần không cần thiết tùy theo nghiệp vụ.

Yêu cầu đọc thêm [API Architecture](.agents/architechture/backend/api_architech.md) để hiểu rõ cấu trúc, trách nhiệm và nguyên tắc thiết kế của mỗi API.

### 5. /app/utils

Chứa các phương thức hỗ trợ có khả năng tái sử dụng giữa nhiều API hoặc module nghiệp vụ.

Các trách nhiệm chính:

- Kiểm tra và chuẩn hóa dữ liệu.
- Xử lý dữ liệu đầu vào dùng chung.
- Trích xuất Bearer Token.
- Hỗ trợ xác thực và kiểm tra quyền người dùng.
- Điều phối các phương thức phát hành token.
- Hỗ trợ xây dựng dữ liệu phản hồi xác thực.

Utils không chịu trách nhiệm quản lý kết nối database, cấu hình hệ thống hoặc điều phối toàn bộ nghiệp vụ của một API.

### 6. /app/service

Chứa các thành phần tích hợp và giao tiếp với những dịch vụ bên ngoài hệ thống Backend.

| Service         | Trách nhiệm                                                  |
| --------------- | -------------------------------------------------------------- |
| ai/             | Tích hợp và giao tiếp với mô hình AI thông qua Ollama. |
| email/          | Tích hợp dịch vụ gửi email.                               |
| object_storage/ | Tích hợp dịch vụ lưu trữ avatar và tệp tin.            |

Các trách nhiệm chính:

- Khởi tạo và cấu hình client giao tiếp với dịch vụ bên ngoài.
- Chuẩn hóa phương thức gọi dịch vụ.
- Xử lý dữ liệu gửi đi và nhận về.
- Xử lý các lỗi liên quan đến dịch vụ tích hợp.
- Cung cấp interface để các module sử dụng.

Service giúp tách biệt logic nghiệp vụ khỏi chi tiết triển khai của các dịch vụ bên ngoài.

### 7. /tests

Chứa các thành phần phục vụ quá trình kiểm thử hệ thống.

- Kiểm thử Core.
- Kiểm thử các API nghiệp vụ.
- Kiểm thử Utils.
- Kiểm thử Service.
- Kiểm thử các cơ chế bảo mật.
- Kiểm thử các trường hợp thành công và thất bại.
- Kiểm thử các trường hợp lỗi và dữ liệu không hợp lệ.

Cấu trúc thư mục kiểm thử được tổ chức tương ứng với cấu trúc mã nguồn.

### 8. /docs

Chứa các tài liệu thiết kế, phát triển, kiểm thử và mô tả kỹ thuật của hệ thống.

- Tài liệu thiết kế chi tiết API (Detailed Design).
- Tài liệu mô tả Codebase.
- Tài liệu Business Code.
- Tài liệu ánh xạ dữ liệu.
- Sơ đồ thiết kế hệ thống.
- Tài liệu triển khai nghiệp vụ.
- Báo cáo kiểm thử.

### 9. /scripts

Chứa các chương trình hỗ trợ quá trình quản trị, phát triển và vận hành hệ thống.

- Khởi tạo tài khoản quản trị.
- Khởi tạo dữ liệu phục vụ kiểm thử.
- Thực hiện các tác vụ hỗ trợ database.

Các script hoạt động độc lập với luồng xử lý request của API.

## III. Mối quan hệ giữa các thành phần

```mermaid
flowchart TD
    CLIENT[Client] --> MIDDLEWARE[Middleware]
    MIDDLEWARE --> ROUTER[Router]
    ROUTER --> MODULE[Module API]

    MODULE --> CORE[Core]
    MODULE --> UTILS[Utils]
    MODULE --> SERVICE[Service]

    UTILS --> CORE
    CORE --> DB[(PostgreSQL)]

    SERVICE --> AI[Ollama]
    SERVICE --> EMAIL[Email Provider]
    SERVICE --> STORAGE[Object Storage]
```

## IV. Nguyên tắc thiết kế Backend

1. Mỗi thành phần phải có phạm vi và trách nhiệm rõ ràng.
2. Core cung cấp nền tảng dùng chung, không phụ thuộc vào nghiệp vụ cụ thể.
3. Router chịu trách nhiệm tiếp nhận và điều hướng request.
4. Modules chịu trách nhiệm xử lý nghiệp vụ.
5. Utils chịu trách nhiệm cung cấp các phương thức hỗ trợ có khả năng tái sử dụng.
6. Service chịu trách nhiệm tích hợp với các dịch vụ bên ngoài.
7. Không triển khai lại các chức năng đã được cung cấp bởi Core, Utils hoặc Service.
8. Hạn chế phụ thuộc trực tiếp giữa các API nghiệp vụ.
9. Mọi API phải tuân thủ cấu trúc response chuẩn của hệ thống.
10. Mọi truy vấn database phải đảm bảo an toàn và có trách nhiệm quản lý transaction rõ ràng.
11. Mọi request phải có Trace ID để phục vụ truy vết.
12. Không để lộ thông tin nhạy cảm trong response hoặc log.
13. Mỗi API cần có tài liệu thiết kế và bộ kiểm thử tương ứng.
14. Mã nguồn phải được kiểm tra về cú pháp, kiểu dữ liệu, định dạng và nghiệp vụ trước khi triển khai.

## V. Mục tiêu thiết kế

- Modularity: Module hóa hệ thống.
- Separation of Concerns: Phân tách trách nhiệm.
- Reusability: Tăng khả năng tái sử dụng mã nguồn.
- Maintainability: Đơn giản hóa quá trình bảo trì.
- Scalability: Tăng khả năng mở rộng hệ thống.
- Testability: Tăng khả năng kiểm thử.
- Security: Đảm bảo an toàn hệ thống.
- Traceability: Tăng khả năng truy vết.
- Consistency: Đảm bảo tính nhất quán của mã nguồn.
- AI-friendly: Chuẩn hóa kiến trúc để lập trình viên và AI Agent có thể phối hợp phát triển hệ thống.
