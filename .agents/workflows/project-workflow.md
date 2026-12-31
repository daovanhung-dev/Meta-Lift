# Meta Lift — quy trình thực hiện task

Áp dụng cho mọi task từ [AGENTS.md](../../AGENTS.md). Thực hiện các bước theo thứ tự và tuân thủ giới hạn cụ thể người dùng đặt cho task.

## 1. Nắm luồng nghiệp vụ

Chạy `git status --short --branch` để xác định nhánh và thay đổi có sẵn. Giữ nguyên công việc ngoài phạm vi. Đọc [BD](../../docs/bd/0.bd.md), xác định vai trò, các bước trước và sau thao tác, dữ liệu và kết quả mong đợi. Khi cần đối chiếu thiết kế, ưu tiên phiên bản mới nhất liên quan.

## 2. Kiểm tra dev3 trước khi làm việc

Người dùng cấp toàn quyền thao tác trên `dev3@100.86.86.86` cho Agent. Agent được chủ động dùng mật khẩu đã cấp để đăng nhập SSH và chạy sudo cho mọi thao tác Agent thấy cần thiết trên server này, không cần xin lại quyền cho từng lệnh. Quyền này áp dụng cho các phiên làm việc tiếp theo cho đến khi người dùng thay đổi hoặc thu hồi.

Trên máy làm việc hiện tại, mật khẩu SSH và sudo của dev3 nằm trong `~/.config/metalift/dev3.sudo` (quyền `0600`). Dùng lời nhắc ẩn hoặc chuyển trực tiếp nội dung file qua stdin cho `sudo -S` khi lệnh không cần stdin riêng. Không in mật khẩu, đưa giá trị vào đối số dòng lệnh, Git, log hoặc báo cáo. Nếu file không có trên máy khác, dùng thông tin xác thực được cấp cho phiên đó.

Kết nối bằng `ssh dev3@100.86.86.86`. Trên server, kiểm tra từng mục sau.

```bash
cd /home/dev3/deploy/metalift
sudo -v
systemctl is-active docker nginx
df -h .
sudo docker compose ps -a
curl -fsS --max-time 10 http://127.0.0.1:8000/health/ready
```

Chỉ chạy lệnh Compose sau khi xác nhận đúng thư mục và dự án Meta Lift. Kiểm tra riêng trạng thái và health của `server` và `postgres`. Từ máy làm việc, kiểm tra đường truy cập công khai.

```bash
curl -fsS --max-time 10 -w ' HTTP %{http_code}\n' https://metalift.s2w.click/health/live
curl -fsS --max-time 10 -w ' HTTP %{http_code}\n' https://metalift.s2w.click/health/ready
```

Báo ngắn tình trạng SSH, sudo, dịch vụ, dung lượng và HTTP trong lượt làm việc. Nếu có lỗi, phân biệt lỗi kết nối, xác thực, container và truy cập công khai. Kiểm tra log liên quan, che dữ liệu nhạy cảm và xử lý trong phạm vi được giao. Tiếp tục phần local khả thi nếu bị chặn, ghi rõ bước chưa thực hiện được. Luôn lấy trạng thái mới cho từng task.

## 3. Phân loại task

Chọn một loại chính và thêm loại bổ trợ khi cần.

| Loại | Công việc |
|---|---|
| `coding` | Phát triển, thay đổi hoặc tái cấu trúc chức năng |
| `fixbug` | Tái hiện, xác định nguyên nhân và sửa lỗi |
| `docs` | Tài liệu, thiết kế và context Agent |
| `test` | Rà soát, kiểm thử và đánh giá |
| `deploy` | Triển khai, cấu hình và vận hành |

## 4. Xác nhận phạm vi

Nêu mục tiêu, thành phần bị ảnh hưởng, giới hạn và tiêu chí nghiệm thu dựa trên yêu cầu, BD và source hiện tại. Đọc [bản đồ context](../INDEX.md) và chỉ nạp kiến trúc, quy tắc, hợp đồng API và migration liên quan. Chủ động xác định phạm vi khi đủ căn cứ. Chỉ hỏi khi còn quyết định quan trọng ảnh hưởng đến kết quả mà tài liệu và source chưa giải đáp.

## 5. Thực hiện và cập nhật dịch vụ

- Tuân thủ kiến trúc và quy tắc của từng thành phần. Rà soát diff, file mới, cấu hình và kiểm tra local theo mục 6 trước khi triển khai.
- Khi source, cấu hình hoặc schema ảnh hưởng đến dịch vụ, tự động triển khai phiên bản mới nhất của task lên dev3, kể cả phần chưa commit. Xác định tập file cần đồng bộ từ diff và các phụ thuộc. Giữ nguyên thay đổi ngoài phạm vi, cấu hình bí mật trên server, volume PostgreSQL, media và dịch vụ khác.
- Ghi nhận phiên bản đang chạy và chuẩn bị phương án quay lại. Đối chiếu [Compose](../../compose.yaml), [hướng dẫn triển khai](../../README.md) và schema thực tế. Sao lưu trước khi thay đổi dữ liệu. Với volume hiện hữu, áp dụng migration còn thiếu đúng thứ tự bằng tài khoản quản trị và dừng khi lỗi. Không dựa vào init script chạy lại khi rebuild.
- Đồng bộ vào đúng thư mục triển khai. Với thay đổi riêng backend, chạy `sudo docker compose up -d --build --wait server`. Với thành phần khác, chỉ cập nhật dịch vụ tương ứng theo cấu hình thực tế. Kiểm tra cấu hình Nginx bằng `sudo nginx -t` trước khi reload nếu có thay đổi.
- Kiểm tra lại mục 2, xem log sau triển khai và xác minh bản đang chạy bằng mã phiên bản hoặc checksum file trong container đối chiếu với source đã triển khai. Kiểm tra hành vi vừa thay đổi qua đường truy cập thực tế. Khi triển khai lỗi, khôi phục phiên bản tương thích với schema, xác minh lại và báo kết quả.
- Nếu chỉ sửa app, build và cài bản mới để kiểm thử trên thiết bị khi có. Nếu chỉ sửa tài liệu hoặc nạp context, không rebuild dịch vụ. Các thay đổi có sẵn ngoài task không tự kích hoạt triển khai.

## 6. Rà soát và kiểm thử

Chọn các hàng tương ứng với phạm vi. Sau triển khai, kiểm tra trên môi trường đích cả luồng thành công, lỗi, phân quyền và các bước liên quan có nguy cơ hồi quy.

| Thành phần | Kiểm tra bắt buộc theo phạm vi |
|---|---|
| Backend | Trong `backend/`, chạy `uv run ruff check .`, `uv run ruff format --check .`, `uv run mypy app`, `uv run pytest`. Kiểm tra API thực tế trên dev3. |
| Mobile | Trong `mobile/`, chạy `flutter analyze`, `flutter test`, build cho nền tảng đích và dùng `flutter devices` để tìm điện thoại thật. Nếu có, cài và mở bản vừa build, thao tác luồng đã sửa với API thực tế. |
| Web | Mở Firefox có giao diện, kiểm tra luồng người dùng, bố cục ở kích thước desktop và mobile, trạng thái giao diện, lỗi console và request liên quan. |
| Database | Đối chiếu migration, schema, ràng buộc và tính toàn vẹn dữ liệu trước và sau thay đổi. |
| Hạ tầng | Kiểm tra container, log, kết nối nội bộ, Nginx và các endpoint công khai. |
| Tài liệu | Rà soát nội dung, đường dẫn, thứ tự hướng dẫn và tính nhất quán với source. |

Khi phát hiện lỗi thuộc phạm vi, sửa rồi lặp lại bước 5 và 6 cho phần bị ảnh hưởng. Nếu thiếu điện thoại thật, Firefox, tài khoản hoặc môi trường cần thiết, ghi rõ giới hạn và phần đã kiểm tra được bằng phương tiện khác.

## 7. Tiêu chuẩn sản phẩm và bàn giao

- Hoàn thiện luồng nghiệp vụ trong phạm vi với API và dữ liệu thực tế. Không dùng dữ liệu giả, placeholder, nút không có tác dụng hoặc hành vi mô phỏng để thể hiện chức năng đã hoàn thành.
- Bảo đảm giao diện nhất quán, có trạng thái đang tải, trống, lỗi và thành công. Giải thích khi thao tác không khả dụng. Loại bỏ nội dung debug, thông tin nội bộ và hướng dẫn phát triển khỏi giao diện.
- Kiểm tra đầu vào, phân quyền, xử lý lỗi và bảo vệ dữ liệu. Áp dụng tiêu chuẩn sản phẩm chính thức cả khi triển khai trên môi trường demo.
- Báo cáo ngắn kết quả, phạm vi thay đổi, dịch vụ và phiên bản đã triển khai, kết quả local, server, thiết bị hoặc Firefox cùng phần chưa xác minh. Chỉ xác nhận hoàn thành các tiêu chí có bằng chứng.
