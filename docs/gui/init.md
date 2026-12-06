# Bản đồ tài liệu GUI

Tài liệu trong `docs/gui` hiện tập trung vào kiến trúc và thành phần backend. Nhánh frontend chưa có tài liệu.

## Cây thư mục

```text
docs/gui/
├── init.md
├── backend/
│   ├── architech.md
│   └── codebase/
│       ├── constant.md
│       ├── database.md
│       ├── middleware.md
│       ├── responses.md
│       ├── trace.md
│       └── security/
│           ├── access_token.md
│           ├── password.md
│           └── refresh_token.md
└── frontend/  # Chưa có file
```

## Tổng quan

- [Backend architecture](backend/architech.md): công nghệ, kiến trúc phân lớp, cấu trúc module API và quy tắc viết mã.
- `backend/codebase/`: tài liệu các thành phần nền tảng:
  - [constant.md](backend/codebase/constant.md): tệp hiện đang để trống.
  - [database.md](backend/codebase/database.md): cấu hình kết nối, Engine, Session và truy vấn database.
  - [middleware.md](backend/codebase/middleware.md): middleware, xử lý exception, validation và trace cho request.
  - [responses.md](backend/codebase/responses.md): cấu trúc response thành công và lỗi.
  - [trace.md](backend/codebase/trace.md): tạo, kiểm tra, truyền và khôi phục Trace ID.
  - `security/`: [access_token.md](backend/codebase/security/access_token.md) mô tả access token; [password.md](backend/codebase/security/password.md) mô tả băm và xác minh mật khẩu; [refresh_token.md](backend/codebase/security/refresh_token.md) mô tả tạo và đối chiếu refresh token.
- `frontend/`: thư mục hiện chưa có tài liệu giao diện.
