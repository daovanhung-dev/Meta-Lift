# Meta Lift

## Chạy backend và PostgreSQL bằng Docker

Yêu cầu Docker Engine và Docker Compose. Tạo file `.env` từ `.env.example` và điền bốn bí mật khác nhau (mỗi giá trị tạo bằng `python -c "import secrets; print(secrets.token_hex(32))"`). Mật khẩu database dùng chuỗi hex để phù hợp với URL kết nối.

```bash
cp .env.example .env
docker compose up -d --build --wait
docker compose ps
```

- API và Swagger local tại http://localhost:8000/docs
- PostgreSQL local tại `127.0.0.1:${POSTGRES_PORT:-5432}`, database `metalift`
- Health local tại http://localhost:8000/health/ready
- Bản dev3 được phục vụ tại https://metalift.s2w.click. PostgreSQL trên dev3 chỉ nghe tại `127.0.0.1:5433`.

## API server cho app và website

Ứng dụng mobile và website dùng `https://metalift.s2w.click` làm production API base URL. Các API nghiệp vụ có prefix `/api/v1`; xem contract theo vai trò trong `docs/lists/apis/`. Swagger/OpenAPI có tại `https://metalift.s2w.click/docs`.

Client lấy base URL từ cấu hình build hoặc runtime. Mobile dùng `API_BASE_URL`; website nên dùng cấu hình môi trường frontend tương ứng. Môi trường phát triển local có thể trỏ về backend local.

Có thể đổi SERVER_PORT và POSTGRES_PORT trong .env. Docker tự khởi tạo schema nghiệp vụ, xác thực và bảng phiên refresh token trong volume mới. Volume duy trì dữ liệu qua restart. Service backend sử dụng role `metalift_app` với quyền giới hạn trên các bảng xác thực.

## Tạo tài khoản và đăng nhập

```bash
docker compose exec server python -m app.modules.auth.create_account --username admin --display-name "Quản trị viên" --role ADMIN
```

CLI yêu cầu nhập và xác nhận mật khẩu ẩn (ít nhất 12 ký tự). Có thể cung cấp `--phone +84901234567` cùng hoặc thay cho `--username`. Vai trò hỗ trợ ADMIN, SALE, TECHNICIAN, CUSTOMER.

Để tạo tài khoản Admin trên server từ máy quản trị, dùng script SSH:

```bash
bash infra/create_admin_remote.sh deploy@server.example /home/deploy/metalift
```

Thay SSH target và thư mục bằng thông tin triển khai thực tế. Script hỏi username, phone và tên hiển thị tại máy quản trị; CLI trên server sẽ hỏi mật khẩu ẩn. SSH user cần có quyền chạy `docker compose`, và service `server` phải đang chạy.

Gọi POST /api/v1/auth/login trên Swagger với identifier và password của tài khoản đã tạo. Xem [contract AU01](docs/lists/apis/auth.md).
Access token có hạn mặc định 15 phút. Refresh token opaque được xoay sau mỗi lần gọi `POST /api/v1/auth/refresh`, có hạn trượt mặc định 30 ngày; backend chỉ lưu HMAC hash của token.

## Database

- [Schema nghiệp vụ](infra/metalift_schema.sql) gồm các bảng từ Class Diagram V1.1, theo giả định thiết kế ghi trong file.
- [SQL xác thực](infra/001_auth.sql) bổ sung thông tin đăng nhập, unique index và bộ đếm giới hạn đăng nhập.
- [SQL phiên refresh token](infra/003_auth_refresh_tokens.sql) lưu hash token và lịch sử xoay để phát hiện replay.

Với volume đã khởi tạo từ schema nghiệp vụ, áp dụng SQL nâng cấp bằng tài khoản quản trị và cấp quyền ứng dụng cho bảng mới. Các SQL migration có thể chạy lại an toàn.

```bash
docker compose exec -T postgres psql -v ON_ERROR_STOP=1 -U metalift_owner -d metalift < infra/001_auth.sql
docker compose exec postgres sh /docker-entrypoint-initdb.d/002_app_role.sh
docker compose exec -T postgres psql -v ON_ERROR_STOP=1 -U metalift_owner -d metalift < infra/003_auth_refresh_tokens.sql
docker compose exec -T postgres psql -v ON_ERROR_STOP=1 -U metalift_owner -d metalift < infra/004_auth_refresh_role.sql
```

Khi đổi mật khẩu role ứng dụng trên volume có sẵn, cập nhật .env, tạo lại container postgres để nạp biến môi trường mới, chạy script cấp quyền ở trên rồi tạo lại container server.

Xem [README backend](backend/README.md) để chạy các quality gate bằng uv.
