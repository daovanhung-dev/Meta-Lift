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

Có thể đổi SERVER_PORT và POSTGRES_PORT trong .env. Docker khởi tạo các bảng account, xác thực, audit và idempotency khi tạo volume mới. Volume duy trì dữ liệu qua restart. Service backend sử dụng role `metalift_app` với quyền giới hạn trên các bảng ứng dụng cần dùng.

## Tạo tài khoản và đăng nhập

```bash
docker compose exec server python -m app.modules.auth.create_account --username admin --display-name "Quản trị viên" --role ADMIN
```

CLI yêu cầu nhập và xác nhận mật khẩu ẩn (ít nhất 12 ký tự). Có thể cung cấp `--phone +84901234567` cùng hoặc thay cho `--username`. Vai trò hỗ trợ ADMIN, SALE, TECHNICIAN, CUSTOMER.

Admin mới mặc định có scope `GLOBAL`. Tạo Admin theo dõi các Sale được giao bằng `--admin-scope SALES_MANAGER` và truyền `--managed-sale-id <UUID-SALE>` một lần cho mỗi Sale. Cập nhật Admin hiện hữu bằng `python -m app.modules.auth.configure_admin_scope --admin-id <UUID-ADMIN> --admin-scope SALES_MANAGER --managed-sale-id <UUID-SALE>`; khi chuyển về `GLOBAL`, bỏ các cờ `--managed-sale-id`.

Để tạo tài khoản Admin trên server từ máy quản trị, dùng script SSH:

```bash
bash infra/create_admin_remote.sh deploy@server.example /home/deploy/metalift
```

Thay SSH target và thư mục bằng thông tin triển khai thực tế. Script hỏi username, phone và tên hiển thị tại máy quản trị; CLI trên server sẽ hỏi mật khẩu ẩn. SSH user cần có quyền chạy `docker compose`, và service `server` phải đang chạy.

Gọi POST /api/v1/auth/login trên Swagger với identifier và password của tài khoản đã tạo. Xem [contract AU01](docs/lists/apis/auth.md).
Access token có hạn mặc định 15 phút. Refresh token opaque được xoay sau mỗi lần gọi `POST /api/v1/auth/refresh`, có hạn trượt mặc định 30 ngày; backend chỉ lưu HMAC hash của token.

## Database

- [Schema PostgreSQL](infra/metalift_schema.sql) tạo các bảng nền account, auth, audit và idempotency. Compose áp dụng migration nghiệp vụ, Android Push và QT-KT theo thứ tự trước khi cấp quyền cho role ứng dụng.
- Role ứng dụng được khởi tạo từ [script Compose](infra/001_app_role.sh). Migration `20270106_push_app_permissions.sql` cấp lại quyền Push sau khi role đã tồn tại, cả khi tạo volume mới lẫn nâng cấp volume hiện hữu.

Với volume hiện hữu, áp dụng migration tiến tới bằng tài khoản quản trị. Các migration SQL dưới đây có thể chạy lại an toàn và không xóa dữ liệu account hiện hữu. Không chạy lại script `014_app_role.sh` chỉ để cập nhật quyền Push vì script này cũng cập nhật mật khẩu role theo cấu hình môi trường.

    docker compose exec -T postgres psql -v ON_ERROR_STOP=1 -U metalift_owner -d metalift < infra/migrations/20261224_employee_creation.sql
    docker compose exec -T postgres psql -v ON_ERROR_STOP=1 -U metalift_owner -d metalift < infra/migrations/20261225_admin_api_workflows.sql
    docker compose exec -T postgres psql -v ON_ERROR_STOP=1 -U metalift_owner -d metalift < infra/migrations/20261226_admin_api_audit_and_read_support.sql
    docker compose exec -T postgres psql -v ON_ERROR_STOP=1 -U metalift_owner -d metalift < infra/migrations/20261227_admin_domain_sources.sql
    docker compose exec -T postgres psql -v ON_ERROR_STOP=1 -U metalift_owner -d metalift < infra/migrations/20261228_guest_apis.sql
    docker compose exec -T postgres psql -v ON_ERROR_STOP=1 -U metalift_owner -d metalift < infra/migrations/20261229_sale_apis.sql
    docker compose exec -T postgres psql -v ON_ERROR_STOP=1 -U metalift_owner -d metalift < infra/migrations/20261230_engineer_read_apis.sql
    docker compose exec -T postgres psql -v ON_ERROR_STOP=1 -U metalift_owner -d metalift < infra/migrations/20261231_admin_lead_intake.sql
    docker compose exec -T postgres psql -v ON_ERROR_STOP=1 -U metalift_owner -d metalift < infra/migrations/20270101_workflow.sql
    docker compose exec -T postgres psql -v ON_ERROR_STOP=1 -U metalift_owner -d metalift < infra/migrations/20270102_chat.sql
    docker compose exec -T postgres psql -v ON_ERROR_STOP=1 -U metalift_owner -d metalift < infra/migrations/20270103_service.sql
    docker compose exec -T postgres psql -v ON_ERROR_STOP=1 -U metalift_owner -d metalift < infra/migrations/20261231_android_push.sql
    docker compose exec -T postgres psql -v ON_ERROR_STOP=1 -U metalift_owner -d metalift < infra/migrations/20270104_qt_kt_site_workflow.sql
    docker compose exec -T postgres psql -v ON_ERROR_STOP=1 -U metalift_owner -d metalift < infra/migrations/20270105_qt_kt_internal_tasks.sql
    docker compose exec -T postgres psql -v ON_ERROR_STOP=1 -U metalift_owner -d metalift < infra/migrations/20270106_push_app_permissions.sql
    docker compose exec -T postgres psql -v ON_ERROR_STOP=1 -U metalift_owner -d metalift < infra/migrations/20270107_commercial_automation.sql
    docker compose exec -T postgres psql -v ON_ERROR_STOP=1 -U metalift_owner -d metalift < infra/migrations/20270108_commercial_worker_recovery.sql
    docker compose exec -T postgres psql -v ON_ERROR_STOP=1 -U metalift_owner -d metalift < infra/migrations/20270109_service_feedback.sql
    docker compose exec -T postgres psql -v ON_ERROR_STOP=1 -U metalift_owner -d metalift < infra/migrations/20270110_production_readiness.sql
    docker compose exec -T postgres psql -v ON_ERROR_STOP=1 -U metalift_owner -d metalift < infra/migrations/20270111_production_release_readiness.sql

Hoặc dùng script tự động áp dụng đúng thứ tự kèm ghi nhận checksum vào bảng `metalift.schema_migrations`:

```bash
bash infra/apply_migrations.sh
```

### Đóng gói Docker chuyển sang máy chủ Production mới

```bash
# Đặt phiên bản image cố định trong .env (ví dụ METALIFT_IMAGE_TAG=1.0.0)
docker compose build server
docker save metalift-server:1.0.0 | gzip > metalift-server-1.0.0.tar.gz
# Trên server mới: docker load < metalift-server-1.0.0.tar.gz && cấu hình .env từ .env.example
# Dùng deploy/nginx/metalift.conf.template để sinh cấu hình Nginx theo tên miền mới.
```

Với volume mới, Compose tự chạy các migration ở trên sau schema và chạy `014_app_role.sh` trước các migration `20270106_push_app_permissions.sql` và `20270107_commercial_automation.sql`. Với volume hiện hữu chưa có `metalift_app`, chỉ chạy script tạo role sau khi đã áp dụng các migration tạo bảng; sau đó chạy các migration phân quyền và thương mại. Nếu role đã tồn tại, chỉ chạy các migration SQL còn thiếu.

Init scripts chỉ chạy khi PostgreSQL tạo volume mới. Với volume hiện hữu, chạy lần lượt các migration theo thứ tự trên bằng tài khoản quản trị; chúng không xóa hoặc reset dữ liệu.

Xem [README backend](backend/README.md) để chạy các quality gate bằng uv.
