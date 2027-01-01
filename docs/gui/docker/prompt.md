# Hướng dẫn Cấu hình `.env`, Build 3 Docker Image & Triển khai Production — Meta Lift

Tài liệu chuẩn hóa trọn bộ quy trình từ cấu hình `.env` cho từng hệ thống, build 3 Docker image (`metalift-backend`, `metalift-web`, `metalift-db` kèm bước nhập tài khoản Admin đầu tiên), chuyển lên server qua SSH, cấu hình Production cho tới lệnh kiểm tra nghiệm thu.

---

## 1. Cấu trúc `.env` của từng hệ thống

### 1.1. Docker Compose gốc (`.env` tại thư mục dự án trên server Production)

Sao chép từ [.env.example](../../../.env.example), phân quyền `chmod 600 .env`, **tuyệt đối không commit vào Git**. Dùng chung để nạp môi trường cho 4 container (`postgres`, `server`, `worker`, `web`) trong [compose.yaml](../../../compose.yaml):

```dotenv
# --- Môi trường, phiên bản image & cổng nội bộ ---
APP_ENV=production
LOG_LEVEL=INFO
METALIFT_IMAGE_TAG=1.0.0
SERVER_PORT=8000
WEB_PORT=8080
POSTGRES_PORT=5432
METALIFT_API_UPSTREAM=http://server:8000

# --- Database PostgreSQL (dùng chuỗi hex 64 ký tự để an toàn URL) ---
POSTGRES_PASSWORD=<64-hex-cho-metalift_owner>
METALIFT_DB_PASSWORD=<64-hex-cho-metalift_app>
DATABASE_POOL_SIZE=5
DATABASE_MAX_OVERFLOW=10

# --- Bảo mật JWT & Refresh Token (bắt buộc >= 32 byte UTF-8) ---
JWT_SECRET_KEY=<64-hex-ngau-nhien>
REFRESH_TOKEN_PEPPER=<64-hex-ngau-nhien>
JWT_ISSUER=metalift-api
JWT_AUDIENCE=metalift-client
JWT_ACCESS_TOKEN_EXPIRE_MINUTES=15
REFRESH_TOKEN_EXPIRE_DAYS=30

# --- Tên miền công khai, Media & CORS ---
# Khi APP_ENV=production, BẮT BUỘC dùng HTTPS domain thật (không dùng 127.0.0.1/localhost).
MEDIA_PUBLIC_BASE_URL=https://metalift.example.com
CORS_ALLOWED_ORIGINS=["https://metalift.example.com"]

# --- Mặc định nghiệp vụ ---
CUSTOMER_INITIAL_PASSWORD=1234567890

# --- Trợ lý AI Ollama & Push Notification ---
OLLAMA_URL=http://172.18.0.1:11434
OLLAMA_MODEL=qwen2.5:1.5b
OLLAMA_CHAT_MODEL=
# Để trống nếu dùng poll Android 3s / WorkManager 15 phút (DEC-013)
FCM_SERVICE_ACCOUNT_JSON=
```

Lệnh sinh nhanh 4 khóa ngẫu nhiên 64 ký tự hex:

```bash
python3 -c 'import secrets; [print(secrets.token_hex(32)) for _ in range(4)]'
```

### 1.2. Backend & Worker (`backend/.env` — chỉ dùng khi chạy trực tiếp ngoài Docker)

Khi chạy trong Docker Compose, `server` và `worker` tự động nhận biến từ `.env` gốc (và `DATABASE_URL` được ghép sẵn thành `postgresql+psycopg://metalift_app:${METALIFT_DB_PASSWORD}@postgres:5432/metalift`). Khi chạy local với `uv run uvicorn`, đặt `backend/.env` theo [config.py](../../../backend/app/core/config.py):

```dotenv
APP_ENV=development
LOG_LEVEL=INFO
DATABASE_URL=postgresql+psycopg://metalift_app:<METALIFT_DB_PASSWORD>@127.0.0.1:5432/metalift
DATABASE_POOL_SIZE=5
DATABASE_MAX_OVERFLOW=10
JWT_SECRET_KEY=<toi-thieu-32-byte>
REFRESH_TOKEN_PEPPER=<toi-thieu-32-byte>
JWT_ISSUER=metalift-api
JWT_AUDIENCE=metalift-client
JWT_ACCESS_TOKEN_EXPIRE_MINUTES=15
REFRESH_TOKEN_EXPIRE_DAYS=30
CORS_ALLOWED_ORIGINS=["http://127.0.0.1:8080"]
CUSTOMER_INITIAL_PASSWORD=1234567890
MEDIA_STORAGE_ROOT=.data/media
MEDIA_PUBLIC_BASE_URL=http://127.0.0.1:8000
OLLAMA_URL=http://127.0.0.1:11434
OLLAMA_MODEL=qwen2.5:1.5b
OLLAMA_CHAT_MODEL=
FCM_SERVICE_ACCOUNT_JSON=
```

### 1.3. Database PostgreSQL (`postgres` trong `.env` gốc)

Container `metalift-db` đọc trực tiếp từ `.env` gốc các biến sau:

| Biến | Vai trò | Ghi chú |
|---|---|---|
| `POSTGRES_DB` | Tên database (`metalift`) | Cố định trong `compose.yaml` |
| `POSTGRES_USER` | Chủ sở hữu schema (`metalift_owner`) | Dùng cho migration & quản trị |
| `POSTGRES_PASSWORD` | Mật khẩu `metalift_owner` | Bắt buộc, sinh ngẫu nhiên 64 hex |
| `METALIFT_DB_PASSWORD` | Mật khẩu role `metalift_app` | Được `014_app_role.sh` tự gán khi init DB mới |
| `POSTGRES_PORT` | Cổng bind localhost (`5432`) | Chỉ mở trên `127.0.0.1` |

### 1.4. Web PWA (`mobile/.env` + biến runtime Nginx container)

Tham chiếu [mobile/.env.example](../../../mobile/.env.example) (**không chứa bí mật** vì file được đóng gói công khai vào client):

```dotenv
APP_ENV=production
# Đặt AUTO để Web PWA tự dùng cùng domain/origin của trình duyệt (dễ đổi domain sau này)
API_BASE_URL=AUTO
CONNECT_TIMEOUT_MS=10000
RECEIVE_TIMEOUT_MS=15000
```

Biến runtime riêng cho container `metalift-web` ([mobile/Dockerfile](../../../mobile/Dockerfile)):
- `METALIFT_API_UPSTREAM=http://server:8000` — địa chỉ Backend nội bộ để Nginx bên trong container `web` proxy `/api/`, `/health/`, `/docs`, `/redoc`, `/openapi.json`.

### 1.5. Mobile Android / iOS (`mobile/.env` & ký số Android)

- `mobile/.env` (dùng khi build APK/AAB/IPA):

```dotenv
APP_ENV=production
API_BASE_URL=https://metalift.example.com
CONNECT_TIMEOUT_MS=10000
RECEIVE_TIMEOUT_MS=15000
```

- `mobile/android/key.properties` (**chỉ lưu cục bộ, tuyệt đối không commit** — dùng khi build Android Release):

```properties
storePassword=<mat-khau-keystore>
keyPassword=<mat-khau-key>
keyAlias=<ten-alias>
storeFile=/duong/dan/tuyet/doi/metalift-release.jks
```

---

## 2. Lệnh Build Image Server (`metalift-backend`)

Image `metalift-backend` dùng chung cho cả API server (`uvicorn`) và nền `worker`. Chạy tại thư mục gốc `Meta_Lift/`:

```bash
export TAG=1.0.0

docker build \
  -t metalift-backend:${TAG} \
  -t metalift-backend:latest \
  ./backend
```

*(Tùy chọn build sạch không dùng cache: thêm cờ `--no-cache` sau `docker build`.)*

---

## 3. Lệnh Build Image Web (`metalift-web`)

Bước 3.1 — Build bản Flutter Web PWA mới nhất (dùng `API_BASE_URL=AUTO` để chạy linh hoạt trên mọi domain cùng origin, hoặc truyền `https://domain-cua-ban.com`):

```bash
cd mobile
flutter pub get
flutter build web --release --dart-define=API_BASE_URL=AUTO
cd ..
```

Bước 3.2 — Đóng gói vào image Nginx `metalift-web`:

```bash
export TAG=1.0.0

docker build \
  -t metalift-web:${TAG} \
  -t metalift-web:latest \
  ./mobile
```

---

## 4. Lệnh Build Image Database (`metalift-db` — nhập tài khoản & mật khẩu Admin rồi build)

Chạy script tương tác [infra/build_db_image.sh](../../../infra/build_db_image.sh). Script sẽ lần lượt yêu cầu nhập:
- **Tài khoản Admin** (mặc định `admin`)
- **Tên hiển thị Admin** (mặc định `Admin`)
- **Mật khẩu Admin** (nhập ẩn, tối thiểu 10 ký tự + nhập lại xác nhận)

Sau đó script tự băm **Argon2id**, truyền qua **Docker BuildKit `--secret`** (không lộ mật khẩu dạng rõ trong `docker history`), ghi vào `/docker-entrypoint-initdb.d/022_seed_admin.sql` và build `metalift-db:${TAG}`:

```bash
export TAG=1.0.0
bash infra/build_db_image.sh "${TAG}"
```

> **Lưu ý:**
> - Máy build cần có `uv` (cùng thư mục `backend/`) hoặc đã build trước `metalift-backend:${TAG}` ở mục 2 để băm Argon2id.
> - Tài khoản Admin nhúng trong `022_seed_admin.sql` chỉ tự tạo khi khởi chạy **volume PostgreSQL mới hoàn toàn** (an toàn, không ghi đè DB đã có sẵn dữ liệu).

---

## 5. Lệnh Chuyển vào Server thông qua SSH

Bước 5.1 — Đóng gói cả 3 image thành 1 file nén `.tar.gz` trên máy build:

```bash
export TAG=1.0.0
export PROD_SSH="deploy@<IP-HOAC-DOMAIN-SERVER>"
export PROD_DIR="/opt/metalift"

docker save \
  metalift-backend:${TAG} \
  metalift-web:${TAG} \
  metalift-db:${TAG} \
  | gzip > "metalift-images-${TAG}.tar.gz"
```

Bước 5.2 — Tạo thư mục đích trên server và chuyển toàn bộ gói cài đặt qua SSH:

```bash
ssh "${PROD_SSH}" "mkdir -p ${PROD_DIR}/deploy/nginx ${PROD_DIR}/infra/migrations"

scp "metalift-images-${TAG}.tar.gz" "${PROD_SSH}:${PROD_DIR}/"
scp compose.yaml .env.example "${PROD_SSH}:${PROD_DIR}/"
scp deploy/nginx/metalift-docker.conf.template "${PROD_SSH}:${PROD_DIR}/deploy/nginx/"
scp infra/apply_migrations.sh "${PROD_SSH}:${PROD_DIR}/infra/"
rsync -az infra/migrations/ "${PROD_SSH}:${PROD_DIR}/infra/migrations/"
```

---

## 6. Lệnh Cấu hình trên Server Production

Đăng nhập vào server Production (`ssh "${PROD_SSH}"`) và chạy lần lượt các bước sau:

### 6.1. Nạp 3 Docker image từ file `.tar.gz`

```bash
cd /opt/metalift
export TAG=1.0.0

gunzip -c "metalift-images-${TAG}.tar.gz" | docker load
rm -f "metalift-images-${TAG}.tar.gz"
```

### 6.2. Tạo và cấu hình `.env` Production

```bash
cp -n .env.example .env
chmod 600 .env

# Sinh 4 bí mật mới hoàn toàn cho Production
python3 -c 'import secrets; [print(secrets.token_hex(32)) for _ in range(4)]'

# Mở file .env và điền:
#   APP_ENV=production
#   METALIFT_IMAGE_TAG=1.0.0
#   MEDIA_PUBLIC_BASE_URL=https://<domain-production>
#   CORS_ALLOWED_ORIGINS=["https://<domain-production>"]
#   POSTGRES_PASSWORD, METALIFT_DB_PASSWORD, JWT_SECRET_KEY, REFRESH_TOKEN_PEPPER
nano .env
```

### 6.3. Khởi chạy stack Docker (Postgres + Server + Worker + Web)

```bash
docker compose up -d --no-build
```

*(Nếu nâng cấp trên DB đã tồn tại dữ liệu từ phiên bản trước, chạy thêm lệnh áp dụng migration tăng dần:)*

```bash
DOCKER_SUDO=1 bash infra/apply_migrations.sh
# Hoặc nếu user nằm trong nhóm docker:
bash infra/apply_migrations.sh
```

### 6.4. Cấu hình Nginx Reverse Proxy & Chứng chỉ HTTPS (Let's Encrypt)

```bash
export METALIFT_DOMAIN="metalift.example.com"
export METALIFT_WEB_PORT="8080"

# Cấp chứng chỉ SSL lần đầu (nếu chưa có)
sudo mkdir -p /var/www/certbot
sudo certbot certonly --nginx -d "${METALIFT_DOMAIN}"

# Sinh file cấu hình Nginx từ mẫu Docker (proxy toàn bộ HTTPS -> container metalift-web:8080)
envsubst '${METALIFT_DOMAIN} ${METALIFT_WEB_PORT}' \
  < /opt/metalift/deploy/nginx/metalift-docker.conf.template \
  | sudo tee /etc/nginx/sites-available/metalift >/dev/null

sudo ln -sf /etc/nginx/sites-available/metalift /etc/nginx/sites-enabled/metalift
sudo nginx -t && sudo systemctl reload nginx
```

### 6.5. *(Tùy chọn)* Cấu hình Ollama AI nội bộ trên Server Production

Nếu chạy Ollama trực tiếp trên host Production để `server`/`worker` gọi qua `OLLAMA_URL=http://172.18.0.1:11434`:

```bash
ollama pull qwen2.5:1.5b
# Đảm bảo Ollama lắng nghe trên bridge interface Docker (hoặc cấu hình OLLAMA_URL trong .env)
curl -fsS http://127.0.0.1:11434/api/tags
```

---

## 7. Lệnh Kiểm tra sau Triển khai

### 7.1. Kiểm tra trạng thái container, image và dung lượng đĩa

```bash
cd /opt/metalift
docker compose ps
docker images --format "table {{.Repository}}\t{{.Tag}}\t{{.Size}}" | grep -E "REPOSITORY|metalift-"
df -h /
```

### 7.2. Kiểm tra bảo mật image DB (xác nhận không lộ mật khẩu trong `docker history`)

```bash
docker history --no-trunc metalift-db:1.0.0 | grep -iE "password|argon2" || echo "SAFE: khong lo mat khau trong docker history"
```

### 7.3. Kiểm tra Healthcheck nội bộ & HTTPS công khai

```bash
export METALIFT_DOMAIN="metalift.example.com"

# Kiểm tra nội bộ trên server
curl -fsS http://127.0.0.1:8000/health/live && echo ""
curl -fsS http://127.0.0.1:8000/health/ready && echo ""
curl -fsS http://127.0.0.1:8080/version.json && echo ""

# Kiểm tra công khai qua HTTPS + Nginx
curl -fsS "https://${METALIFT_DOMAIN}/health/live" && echo ""
curl -fsS "https://${METALIFT_DOMAIN}/health/ready" && echo ""
curl -fsS "https://${METALIFT_DOMAIN}/version.json" && echo ""
curl -fsSI "https://${METALIFT_DOMAIN}/" | head -n 5
```

### 7.4. Kiểm tra tài khoản Admin đã seed & đăng nhập API thành công

```bash
# Kiểm tra danh sách tài khoản trong PostgreSQL (phải có Admin GLOBAL vừa nhập ở mục 4)
docker compose exec postgres psql -U metalift_owner -d metalift \
  -c "SELECT username, display_name, role, admin_scope, is_active FROM metalift.user_accounts;"

# Kiểm tra đăng nhập thật bằng tài khoản Admin (nhập mật khẩu ẩn, không lưu shell history)
read -r -p "Admin username: " ADMIN_USER
read -r -s -p "Admin password: " ADMIN_PASS && echo ""
curl -fsS -X POST "https://${METALIFT_DOMAIN}/api/v1/auth/login" \
  -H "Content-Type: application/json" \
  -d "{\"identifier\":\"${ADMIN_USER}\",\"password\":\"${ADMIN_PASS}\"}" \
  | python3 -c 'import json,sys; d=json.load(sys.stdin); print("LOGIN:", d.get("success"), d.get("businessCode"), "user:", (d.get("data") or {}).get("user", {}).get("username"))'
unset ADMIN_PASS
```

### 7.5. Kiểm tra Worker, kết nối Ollama & Log hệ thống

```bash
# Kiểm tra Worker gọi được Ollama
docker compose exec worker python3 -c "import os, urllib.request; print(urllib.request.urlopen(os.environ['OLLAMA_URL'] + '/api/tags', timeout=5).status)"

# Xem log lỗi gần nhất của các dịch vụ
docker compose logs --tail=80 server worker web postgres
```
