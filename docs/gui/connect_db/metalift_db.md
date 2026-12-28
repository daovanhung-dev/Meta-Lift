
# Hướng dẫn kết nối PostgreSQL trong Docker từ xa thông qua SSH Tunnel và Visual Studio Code

## MỤC LỤC

- **1. Mục tiêu và kết quả đầu ra**
  - Kiến trúc hệ thống
- **2. Kiểm tra môi trường**
  - 2.1. Kiểm tra Docker
  - 2.2. Kiểm tra PostgreSQL Container
  - 2.3. Kiểm tra SSH Server
- **3. Cấu hình Server**
  - 3.1. Cấu hình Docker Compose
  - 3.2. Kiểm tra Port Mapping
  - 3.3. Kiểm tra SSH Forwarding
  - 3.4. Bảo mật Firewall và Router
- **4. Cấu hình tại máy Client**
  - 4.1. Kiểm tra kết nối SSH
  - 4.2. Khởi tạo SSH Tunnel
  - 4.3. Tạo cấu hình SSH cố định
  - 4.4. Kiểm tra Tunnel
- **5. Lấy thông tin tài khoản, mật khẩu và Database**
  - 5.1. Lấy tên tài khoản PostgreSQL
  - 5.2. Lấy tên Database
  - 5.3. Lấy mật khẩu đã cấu hình
  - 5.4. Kiểm tra danh sách Database
  - 5.5. Kiểm tra danh sách tài khoản
  - 5.6. Kiểm tra danh sách bảng
- **6. Kết nối PostgreSQL Extension trên VS Code**
  - 6.1. Cài đặt Extension
  - 6.2. Khởi tạo kết nối
  - 6.3. Kiểm tra kết nối
  - 6.4. Xử lý lỗi thường gặp
- **7. Nguyên tắc bảo mật**
- **8. Tổng kết**
- **9. Tài liệu tham khảo**

---

## 1. Mục tiêu và kết quả đầu ra

Xây dựng phương thức truy cập PostgreSQL đang vận hành trong Docker trên Remote Server, cho phép Developer quản trị cơ sở dữ liệu trực tiếp thông qua PostgreSQL Extension của Visual Studio Code.

**Kết quả đầu ra:**

- Truy cập PostgreSQL từ xa thông qua Internet.
- Không cần public trực tiếp cổng PostgreSQL.
- Không cần bổ sung Port Forwarding cho database trên Router.
- Không ảnh hưởng đến Backend, Nginx và các dịch vụ đang vận hành nếu cấu hình hiện tại đã đáp ứng yêu cầu.
- Mã hóa lưu lượng truyền tải thông qua SSH.
- Thực thi SQL và quản trị cơ sở dữ liệu trực tiếp trên VS Code.

### Kiến trúc hệ thống

```text
CLIENT
  └── VS Code PostgreSQL Extension
        └── localhost:15433
              │
        SSH Tunnel (Encrypted)
              │
REMOTE SERVER
  └── 127.0.0.1:5433
        └── Docker Container
              └── PostgreSQL:5432
```

## 2. Kiểm tra môi trường

### 2.1. Kiểm tra Docker

Thực hiện trên Remote Server:

```bash
docker --version
docker compose version
```

**Giải thích:**

- `docker --version`: Kiểm tra phiên bản Docker.
- `docker compose version`: Kiểm tra phiên bản Docker Compose.

### 2.2. Kiểm tra PostgreSQL Container

```bash
sudo docker ps -a --format "table {{.Names}}\t{{.Image}}\t{{.Ports}}\t{{.Status}}"
```

**Giải thích:**

- `docker ps -a`: Liệt kê toàn bộ container.
- `--format`: Tùy chỉnh định dạng hiển thị.
- `.Names`: Tên container.
- `.Image`: Docker Image đang sử dụng.
- `.Ports`: Thông tin ánh xạ cổng.
- `.Status`: Trạng thái hoạt động.

Kết quả mong muốn:

```text
NAMES           IMAGE         PORTS
app-postgres-1  postgres:17   127.0.0.1:5433->5432/tcp
```

PostgreSQL sử dụng cổng `5432` bên trong container và được ánh xạ tới cổng `5433` trên host.

### 2.3. Kiểm tra SSH Server

```bash
sudo systemctl status ssh
sudo ss -lntp | grep sshd
```

**Giải thích:**

- `systemctl status ssh`: Kiểm tra trạng thái SSH Service.
- `ss -lntp`: Liệt kê các tiến trình đang lắng nghe kết nối TCP.
- `grep sshd`: Lọc tiến trình SSH Server.

## 3. Cấu hình Server

### 3.1. Cấu hình Docker Compose

Trong file `docker-compose.yml`, cấu hình service PostgreSQL:

```yaml
services:
  postgres:
    image: postgres:17
    restart: unless-stopped
    environment:
      POSTGRES_USER: ${DB_USER}
      POSTGRES_PASSWORD: ${DB_PASSWORD}
      POSTGRES_DB: ${DB_NAME}
    ports:
      - "127.0.0.1:5433:5432"
    volumes:
      - postgres_data:/var/lib/postgresql/data

volumes:
  postgres_data:
```

**Giải thích:**

| Thông số      | Chức năng                                         |
| --------------- | --------------------------------------------------- |
| `image`       | PostgreSQL Image được sử dụng                  |
| `restart`     | Chính sách tự động khởi động lại container |
| `environment` | Khai báo biến môi trường                       |
| `127.0.0.1`   | Giới hạn truy cập thông qua loopback            |
| `5433`        | Cổng PostgreSQL trên host                         |
| `5432`        | Cổng PostgreSQL trong container                    |
| `volumes`     | Lưu trữ dữ liệu lâu dài                       |

Khai báo thông tin database trong file `.env`:

```env
DB_USER=app_user
DB_PASSWORD=YOUR_SECURE_PASSWORD
DB_NAME=app_db
```

Áp dụng cấu hình nếu triển khai mới hoặc có thay đổi:

```bash
sudo docker compose up -d postgres
```

Trong đó, `-d` cho phép container hoạt động dưới chế độ nền.

**Lưu ý:** Với database đang vận hành, cần giữ nguyên volume dữ liệu hiện tại. Không cần chạy lại Compose nếu port mapping đã chính xác. Thay đổi biến môi trường không tự động đổi mật khẩu của database đã khởi tạo.

### 3.2. Kiểm tra Port Mapping

```bash
sudo docker port app-postgres-1
sudo ss -lntp | grep 5433
```

Kết quả mong muốn:

```text
5432/tcp -> 127.0.0.1:5433
```

### 3.3. Kiểm tra SSH Forwarding

```bash
sudo sshd -T | grep -E 'allowtcpforwarding|disableforwarding|permitopen'
```

Đảm bảo chính sách SSH của tài khoản được sử dụng cho phép Local Port Forwarding tới `127.0.0.1:5433`.

Nếu cần thay đổi cấu hình SSH, kiểm tra cú pháp trước khi reload:

```bash
sudo sshd -t && sudo systemctl reload ssh
```

**Giải thích:**

- `sshd -t`: Kiểm tra tính hợp lệ của cấu hình.
- `&&`: Chỉ thực hiện lệnh tiếp theo khi lệnh trước thành công.
- `reload`: Nạp lại cấu hình SSH.

### 3.4. Bảo mật Firewall và Router

Không cần mở public các cổng PostgreSQL `5432` và `5433`.

Nếu trước đó đã mở các rule UFW tương ứng và không còn nhu cầu sử dụng:

```bash
sudo ufw delete allow 5432/tcp
sudo ufw delete allow 5433/tcp
sudo ufw status
```

Giữ nguyên cấu hình Router và Nginx phục vụ các dịch vụ hiện tại. Tắt các rule NAT dành riêng cho PostgreSQL nếu đã tạo trước đó và không còn sử dụng.

Chỉ cần có một phương thức truy cập SSH hợp lệ thông qua Public IP, DNS hoặc VPN như Tailscale.

## 4. Cấu hình tại máy Client

### 4.1. Kiểm tra kết nối SSH

```bash
ssh -V
ssh -p 22 server_user@server.example.com
```

**Giải thích:**

- `ssh -V`: Kiểm tra phiên bản SSH Client.
- `-p`: Chỉ định cổng SSH.
- `server_user`: Tài khoản Linux trên Remote Server.
- `server.example.com`: DNS hoặc IP của Remote Server.

Nếu Router sử dụng cổng SSH khác, thay `22` bằng WAN Port thực tế.

### 4.2. Khởi tạo SSH Tunnel

```bash
ssh -N \
  -L 127.0.0.1:15433:127.0.0.1:5433 \
  -o ExitOnForwardFailure=yes \
  server_user@server.example.com
```

**Giải thích:**

| Tham số                 | Chức năng                                    |
| ------------------------ | ---------------------------------------------- |
| `-N`                   | Không thực thi shell từ xa                  |
| `-L`                   | Khởi tạo Local Port Forwarding               |
| `127.0.0.1:15433`      | Địa chỉ và cổng trên Client              |
| `127.0.0.1:5433`       | Địa chỉ PostgreSQL trên Server             |
| `ExitOnForwardFailure` | Thoát nếu không thể thiết lập forwarding |

Lưu lượng gửi tới `localhost:15433` trên Client sẽ được chuyển tiếp qua SSH tới `localhost:5433` trên Server.

### 4.3. Tạo cấu hình SSH cố định

```bash
mkdir -p ~/.ssh
chmod 700 ~/.ssh
nano ~/.ssh/config
```

Thêm cấu hình:

```ssh-config
Host app-db
    HostName server.example.com
    User server_user
    Port 22
    LocalForward 127.0.0.1:15433 127.0.0.1:5433
    ExitOnForwardFailure yes
    ServerAliveInterval 60
    ServerAliveCountMax 3
```

**Giải thích:**

- `Host`: Tên định danh kết nối.
- `HostName`: Địa chỉ Remote Server.
- `User`: Tài khoản SSH.
- `Port`: Cổng SSH.
- `LocalForward`: Quy tắc chuyển tiếp cổng.
- `ExitOnForwardFailure`: Thoát khi không thể thiết lập forwarding.
- `ServerAliveInterval`: Kiểm tra kết nối sau mỗi 60 giây không nhận dữ liệu.
- `ServerAliveCountMax`: Ngắt kết nối sau ba lần kiểm tra không nhận phản hồi.

Phân quyền file cấu hình:

```bash
chmod 600 ~/.ssh/config
```

Từ những lần sử dụng tiếp theo, chỉ cần chạy:

```bash
ssh -N app-db
```

Giữ terminal hoạt động trong suốt quá trình sử dụng database.

### 4.4. Kiểm tra Tunnel

Mở terminal khác trên Client:

```bash
nc -vz 127.0.0.1 15433
```

**Giải thích:**

- `nc`: Công cụ Netcat hỗ trợ kiểm tra kết nối mạng.
- `-v`: Hiển thị thông tin kết nối.
- `-z`: Kiểm tra khả năng mở kết nối TCP.

Lệnh này kiểm tra cổng Tunnel phía Client. Cần thực hiện kết nối PostgreSQL thực tế để xác nhận toàn bộ luồng hoạt động.

## 5. Lấy thông tin tài khoản, mật khẩu và Database

Các lệnh dưới đây được thực hiện trên Remote Server.

### 5.1. Lấy tên tài khoản PostgreSQL

```bash
sudo docker exec app-postgres-1 printenv POSTGRES_USER
```

### 5.2. Lấy tên Database

```bash
sudo docker exec app-postgres-1 printenv POSTGRES_DB
```

### 5.3. Lấy mật khẩu đã cấu hình

```bash
sudo docker exec app-postgres-1 printenv POSTGRES_PASSWORD
```

**Giải thích:**

- `docker exec`: Thực thi lệnh bên trong container đang hoạt động.
- `app-postgres-1`: Tên PostgreSQL Container.
- `printenv`: Đọc giá trị biến môi trường.
- `POSTGRES_USER`: Tài khoản khởi tạo PostgreSQL.
- `POSTGRES_DB`: Database khởi tạo.
- `POSTGRES_PASSWORD`: Mật khẩu được khai báo trong môi trường container.

Lưu ý: Các giá trị này phản ánh cấu hình môi trường, có thể khác thông tin xác thực hiện tại nếu database đã được thay đổi sau khi khởi tạo. Nếu hệ thống sử dụng Docker Secrets hoặc `POSTGRES_PASSWORD_FILE`, mật khẩu có thể không tồn tại trực tiếp trong biến môi trường trên.

### 5.4. Kiểm tra danh sách Database

```bash
sudo docker exec app-postgres-1 sh -c \
  'psql -U "$POSTGRES_USER" -d "$POSTGRES_DB" -c "\l"'
```

### 5.5. Kiểm tra danh sách tài khoản

```bash
sudo docker exec app-postgres-1 sh -c \
  'psql -U "$POSTGRES_USER" -d "$POSTGRES_DB" -c "\du"'
```

### 5.6. Kiểm tra danh sách bảng

```bash
sudo docker exec app-postgres-1 sh -c \
  'psql -U "$POSTGRES_USER" -d "$POSTGRES_DB" -c "\dt *.*"'
```

**Giải thích:**

| Tham số    | Chức năng                                       |
| ----------- | ------------------------------------------------- |
| `sh -c`   | Thực thi chuỗi lệnh trong shell của container |
| `psql`    | PostgreSQL Command Line Client                    |
| `-U`      | Chỉ định tài khoản                           |
| `-d`      | Chỉ định database                              |
| `-c`      | Thực thi một lệnh                              |
| `\l`      | Liệt kê database                                |
| `\du`     | Liệt kê tài khoản và thuộc tính quyền     |
| `\dt *.*` | Liệt kê bảng thuộc tất cả schema            |

## 6. Kết nối PostgreSQL Extension trên VS Code

### 6.1. Cài đặt Extension

```bash
code --install-extension ms-ossdata.vscode-pgsql
```

Extension: PostgreSQL by Microsoft.

### 6.2. Khởi tạo kết nối

Mở Visual Studio Code, nhấn `Ctrl + Shift + P` và chọn:

```text
PGSQL: Add New Connection
```

Điền các thông số:

| Thông số      | Giá trị             |
| --------------- | --------------------- |
| Connection Name | Application Database  |
| Server Name     | 127.0.0.1             |
| Port            | 15433                 |
| Authentication  | Password              |
| Username        | app_user              |
| Password        | Mật khẩu PostgreSQL |
| Database        | app_db                |
| SSL Mode        | Prefer                |

Cổng kết nối có thể nằm trong Advanced Connection Settings.

SSL Mode `Prefer` phù hợp với mô hình SSH Tunnel nếu PostgreSQL không bắt buộc TLS. Với hệ thống đã triển khai TLS và chứng chỉ phù hợp, ưu tiên xác minh chứng chỉ máy chủ.

Đảm bảo SSH Tunnel đang hoạt động, sau đó nhấn **Connect** để thiết lập kết nối.

### 6.3. Kiểm tra kết nối

Thực thi truy vấn:

```sql
SELECT
    version(),
    current_database(),
    current_user,
    inet_server_addr(),
    inet_server_port();
```

**Giải thích:**

- `version()`: Kiểm tra phiên bản PostgreSQL.
- `current_database()`: Tên database đang kết nối.
- `current_user`: Tài khoản đang thực thi truy vấn.
- `inet_server_addr()`: Địa chỉ IP phía PostgreSQL.
- `inet_server_port()`: Cổng PostgreSQL đang tiếp nhận kết nối.

Liệt kê các bảng nghiệp vụ:

```sql
SELECT
    table_schema,
    table_name
FROM information_schema.tables
WHERE table_schema NOT IN (
    'pg_catalog',
    'information_schema'
)
ORDER BY table_schema, table_name;
```

Truy vấn liệt kê các bảng và view mà tài khoản hiện tại có quyền truy cập, đồng thời loại bỏ hai schema hệ thống phổ biến.

### 6.4. Xử lý lỗi thường gặp

| Lỗi                           | Hướng xử lý                              |
| ------------------------------ | -------------------------------------------- |
| SSH Connection Refused         | Kiểm tra IP, DNS và cổng SSH              |
| Connection Timeout             | Kiểm tra Firewall, Router hoặc VPN         |
| Address Already in Use         | Thay đổi cổng local 15433                 |
| Password Authentication Failed | Kiểm tra tài khoản và mật khẩu         |
| No pg_hba.conf Entry           | Kiểm tra chính sách xác thực PostgreSQL |
| SSL Error                      | Kiểm tra SSL Mode và chứng chỉ           |
| Database Does Not Exist        | Kiểm tra tên database                      |
| Administratively Prohibited    | Kiểm tra quyền SSH Port Forwarding         |

## 7. Nguyên tắc bảo mật

- Không public trực tiếp PostgreSQL lên Internet khi không cần thiết.
- Sử dụng SSH Key thay cho mật khẩu SSH.
- Ưu tiên truy cập SSH thông qua VPN.
- Sử dụng tài khoản database riêng với quyền tối thiểu.
- Không sử dụng tài khoản Superuser cho các thao tác thông thường.
- Không commit file `.env` hoặc thông tin xác thực lên Git.
- Không công khai mật khẩu trong tài liệu hoặc Portfolio.
- Giữ PostgreSQL Container trong Private Network.
- Phân tách các dịch vụ public và private trên Server.

## 8. Tổng kết

SSH Tunneling cho phép Developer truy cập cơ sở dữ liệu PostgreSQL trong Docker từ xa mà không cần mở trực tiếp cổng database trên Internet.

Giải pháp giúp duy trì tính độc lập giữa tầng Application, Database và Infrastructure, đồng thời giảm phạm vi tiếp xúc của hệ thống với Internet và hạn chế thay đổi đối với môi trường Production.

**Public Application — Private Database — Secure Remote Access.**

## 9. Tài liệu tham khảo

- Docker Port Publishing: https://docs.docker.com/engine/network/port-publishing/
- PostgreSQL Documentation: https://www.postgresql.org/docs/
- OpenSSH Documentation: https://man.openbsd.org/ssh
- PostgreSQL Extension for VS Code: https://marketplace.visualstudio.com/items?itemName=ms-ossdata.vscode-pgsql
