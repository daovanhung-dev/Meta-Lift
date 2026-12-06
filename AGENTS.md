# Meta Lift — hướng dẫn cho agent

## Luồng nạp context

1. Kiểm tra `git status --short --branch`; giữ nguyên thay đổi có sẵn và xác định nhánh/phạm vi làm việc.
2. Đọc [bản đồ context](.agents/INDEX.md) và [bản đồ thiết kế hệ thống](docs/gui/init.md).
3. Chọn tuyến đọc theo yêu cầu:
   - Nghiệp vụ, vai trò hoặc quy tắc: đọc `docs/bd.md`, rồi các sơ đồ UC/AC liên quan.
   - Mô hình dữ liệu: đọc Class Diagram và đối chiếu `infra/metalift_schema.sql` như DDL ứng viên.
   - API: đọc chuẩn request/response/business code dùng chung và contract của vai trò liên quan.
   - Kiểm tra hoặc bàn giao tài liệu: đọc `tools/metalift_docs/README.md` trước khi chọn lệnh.
   - Yêu cầu nạp toàn bộ context: đọc tất cả Markdown thiết kế và API được liên kết trong `docs/gui/init.md`, sau đó xem các file Draw.io cần thiết.
4. Chỉ mở thêm nguồn cần cho tác vụ; lần theo liên kết từ nguồn gốc tới đặc tả và ghi nhận chỗ thiếu hoặc mâu thuẫn.

## Ranh giới nguồn và trạng thái

- `docs/bd.md` là nguồn nghiệp vụ duy nhất hiện có trong checkout.
- V1.1 UC/AC/Class/SD là ứng viên rà soát chưa được phê duyệt; V1.0 là phiên bản trước đó.
- API là đặc tả thiết kế, không chứng minh endpoint đã tồn tại hoặc chạy. Mặc định suy diễn trong API Sale/Guest không phải sự kiện được BD xác nhận; các điểm Admin còn mở phải được giữ là mở nếu chưa có nguồn quyết định.
- `infra/metalift_schema.sql` là DDL ứng viên, chưa được áp dụng; không coi giả định M-01/M-02 là mô hình nghiệp vụ đã duyệt.
- Không khẳng định hành vi runtime, triển khai, tích hợp hoặc QA hiển thị nếu chưa có bằng chứng tương ứng.

## Luồng thay đổi tài liệu

- Với thiết kế hệ thống, truy nguyên từ BD, cập nhật các sơ đồ/ma trận liên quan và giữ đồng bộ Markdown với Draw.io.
- Với API, đọc chuẩn dùng chung và contract liền kề; đồng bộ catalog, schema, trạng thái, lỗi, ví dụ và truy vết nghiệp vụ.
- Trước khi kết thúc, xem diff để giữ thay đổi trong phạm vi; kiểm tra liên kết và nêu rõ kiểm tra nào đã hoặc chưa thực hiện.
- Không chạy generator hoặc validator trước khi đọc hướng dẫn và xác định tác động ghi file của lệnh.

Xem các quy tắc và quy trình chuyên biệt trong [.agents/INDEX.md](.agents/INDEX.md).
