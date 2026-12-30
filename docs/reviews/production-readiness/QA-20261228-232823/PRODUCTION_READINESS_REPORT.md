# Meta Lift · Báo cáo kiểm thử E2E production-readiness trên QA local

**QA-20261228-232823 · DỪNG TẠI M10 / ENV-001 · Cập nhật 2026-12-29 00:15 +07:00.** N/A = không áp dụng. UNKNOWN hoặc NOT_VERIFIED = chưa biết hoặc chưa xác minh.

## 1. Thông tin lần kiểm thử

| Thuộc tính | Giá trị |
| --- | --- |
| Run ID | QA-20261228-232823 |
| Ngày kiểm thử | 2026-12-28 (Asia/Ho_Chi_Minh) |
| Git branch | develop |
| Git commit | ec1d49c683091ae0b10f1f4069818e75fdb91eda |
| Diff ngoài commit | README.md, compose.yaml, migration quyền Push, regression test và báo cáo RUN; các thay đổi thuộc QA-001, không deploy lên dev3/production. |
| Backend version | QA image sha256:01fa85ba0e491570f5ab519e9d5b0936756fa76c7f5350bc57b03607b8d7f9cb; các file được kiểm tra có hash khớp checkout. |
| Worker version | Cùng QA image ID với server; hash maintenance/worker.py khớp checkout. |
| Mobile version | NOT_TESTED; không build hoặc cài APK. |
| APK package và SHA-256 | NOT_TESTED; không có thiết bị Android trong ADB. |
| Server environment | QA local metalift-bd-qa (APP_ENV=test, server 127.0.0.1:8002); dev3 chỉ kiểm tra đọc. |
| Database environment | QA local PostgreSQL metalift, volume metalift-bd-qa_postgres_data; migration quyền Push đã áp dụng. Regression DB riêng chỉ dùng dữ liệu tổng hợp và đã xóa sau kiểm thử. |
| Device | Không có thiết bị Android được liệt kê. |
| Android version | NOT_TESTED |
| ADB serial (che, dùng D1/D2) | N/A; không có serial. |
| BD version | docs/bd/bd.md tại commit ec1d49c683091ae0b10f1f4069818e75fdb91eda. |
| QT-KT-01 và trạng thái | Bản dự thảo ngày 26/12/2026; chưa dùng để xác nhận nghiệp vụ trong lượt này. |
| Skill version | Bản trong checkout tại commit ec1d49c683091ae0b10f1f4069818e75fdb91eda. |
| Seed version | S1 trong plan; chưa tạo/nhập seed. |
| Phạm vi kiểm thử | M01–M11 được kiểm tra một phần hoặc đầy đủ; M10 dừng phiên theo quy tắc blocker đầu tiên. M12–M15 và UI nghiệp vụ chưa chạy. |
| Ngoại lệ | Cho phép sửa QA-001: cập nhật migration/Compose, áp dụng grant trên QA local và chạy regression. Không sửa/deploy dev3 hoặc production. Không dùng tổng đài riêng. |
| Giờ ban đầu và cấu hình cần phục hồi | Không đổi đồng hồ, timezone, mạng, notification permission hoặc adb reverse. |
| Mốc cập nhật | 2026-12-29 00:15 +07:00 |
| Trạng thái cuối cùng | M07 technical PASSED, QA-001 đã khắc phục; dừng tại M10 do ENV-001. Chưa đủ bằng chứng production readiness. |

## 2. Tổng quan

Số liệu đếm theo trạng thái từng Test ID ở mục 3; không cộng lại 32 bước QT-KT trong mục 4.

| Phân hệ | Tổng test case | Passed | Failed | Blocked | Human Required | Not Tested | Out of Scope | In Progress |
| --- | --- | --- | --- | --- | --- | --- | --- | --- |
| Môi trường | 16 | 5 | 0 | 1 | 0 | 5 | 0 | 5 |
| Tài khoản và phân quyền | 43 | 0 | 0 | 0 | 0 | 43 | 0 | 0 |
| Tiếp nhận khách hàng | 17 | 0 | 0 | 0 | 0 | 17 | 0 | 0 |
| Chăm sóc khách hàng | 25 | 0 | 0 | 0 | 0 | 25 | 0 | 0 |
| Hợp đồng | 41 | 0 | 0 | 0 | 0 | 41 | 0 | 0 |
| Khảo sát kỹ thuật | 134 | 0 | 0 | 0 | 0 | 134 | 0 | 0 |
| Sản xuất và thi công | 97 | 0 | 0 | 0 | 0 | 97 | 0 | 0 |
| Kiểm định và bàn giao | 32 | 0 | 0 | 0 | 0 | 32 | 0 | 0 |
| Bảo trì và bảo dưỡng | 36 | 0 | 0 | 0 | 0 | 36 | 0 | 0 |
| AI và tự động hóa | 15 | 0 | 0 | 12 | 0 | 3 | 0 | 0 |
| Thông báo | 52 | 0 | 0 | 2 | 0 | 50 | 0 | 0 |
| Kiểm thử xuyên suốt | 18 | 0 | 0 | 1 | 0 | 17 | 0 | 0 |
| Tổng cộng | 526 | 5 | 0 | 16 | 0 | 500 | 0 | 5 |

## 3. Kết quả từng chức năng

### Môi trường

| Test ID | BD Reference | Chức năng | Vai trò | Kết quả mong đợi | Kết quả thực tế | Status | Issue ID | Evidence |
| --- | --- | --- | --- | --- | --- | --- | --- | --- |
| M01 | §4.1 | Mốc source | Ops | Đúng repo, nhận diện mọi khác biệt có ảnh hưởng | Đã xác nhận repo ở nhánh develop, HEAD ec1d49c683091ae0b10f1f4069818e75fdb91eda; ban đầu không có thay đổi worktree. Báo cáo của RUN này là artifact mới duy nhất. | PASSED | N/A | ~/.local/state/metalift/qa/QA-20261228-232823/environment.md |
| M02 | §4.1 | Kết nối dev3 | Ops | Đọc được đúng máy, dịch vụ active, ghi dung lượng | SSH tới dev3 và xác thực sudo thành công. Docker và Nginx active; server và PostgreSQL healthy, worker Up; còn 24 GiB (53% đã dùng); nginx -t và ready nội bộ đạt. | PASSED | N/A | ~/.local/state/metalift/qa/QA-20261228-232823/environment.md |
| M03 | §4.1 | Proxy và sức khỏe API | Ops | TLS hợp lệ, HTTP 200, success và status tương ứng | QA /health/ready và HTTPS công khai /health/live, /health/ready đều trả HTTP 200 với success=true. curl xác minh TLS thành công. | PASSED | N/A | ~/.local/state/metalift/qa/QA-20261228-232823/environment.md |
| M04 | §4.1 | Cách ly hệ thống thử | Ops | API 8002 loopback, DB riêng, dữ liệu và tích hợp chỉ QA | Một phần: API QA bind 127.0.0.1:8002; PostgreSQL bind 127.0.0.1:5435; volume DB/media và network riêng; APP_ENV=test và QA media base đã xác nhận. Các compose override được metadata tham chiếu không còn trên đĩa; chưa xác minh đầy đủ đích tích hợp ngoài. | IN_PROGRESS | N/A | ~/.local/state/metalift/qa/QA-20261228-232823/environment.md |
| M05 | §4.1 | Bản server và worker | Ops | Xác định phiên bản của từng nơi, API và worker QA tương thích | Một phần: server và worker QA cùng image sha256:01fa85ba0e491570f5ab519e9d5b0936756fa76c7f5350bc57b03607b8d7f9cb; hash các file API, QT workflow và maintenance worker được chọn khớp checkout. Chưa so sánh OpenAPI đầy đủ và chưa lấy hash worker trên dev3. | IN_PROGRESS | N/A | ~/.local/state/metalift/qa/QA-20261228-232823/environment.md |
| M06 | §4.1 | PostgreSQL và schema | Ops | DB nhận kết nối, tồn tại cấu trúc dùng cho cả hai nhánh | Một phần: PostgreSQL nhận kết nối chỉ đọc; site_workflow_tasks, push_devices, push_delivery_outbox và service_checkins tồn tại trong schema metalift. Chưa đối chiếu đầy đủ migration/schema cho hai nhánh workflow. | IN_PROGRESS | N/A | ~/.local/state/metalift/qa/QA-20261228-232823/M07-readonly.md |
| M07 | §4.1, QA-001 | Quyền phát thông báo | Ops | App có đường hợp lệ để đọc thiết bị, ghi outbox và lấy ID khi tạo thông báo | Đã áp dụng migration quyền Push trên QA; cả 9 quyền cần thiết của metalift_app đều true. Kiểm thử qua caller role tạo đủ 4 loại notification và enqueue đúng thiết bị active; GLASS-6 và MASONRY-4 đều qua. Chưa kiểm thử phân công Lead qua UI. | PASSED | QA-001 | ~/.local/state/metalift/qa/QA-20261228-232823/fix/qa-regression.md |
| M08 | §4.1 | Kho media | Ops | Thư mục riêng, process truy cập được, URL máy thật tới đúng QA | Process QA UID 999 tạo/đọc/xóa được file tạm trong media volume; chưa xác minh URL từ client. | IN_PROGRESS | N/A | ~/.local/state/metalift/qa/QA-20261228-232823/fix/qa-regression.md |
| M09 | §4.1 | Worker tự chạy | Ops | Đúng process và múi giờ, không lặp lỗi bất thường | Worker đang chạy, restart_count=0; cửa sổ log đã xem không có lỗi gần đây; đồng hồ UTC worker/DB lệch dưới 1 giây. | PASSED | N/A | ~/.local/state/metalift/qa/QA-20261228-232823/fix/qa-regression.md |
| M10 | §8.8 | Kết nối Ollama | Ops | Có dịch vụ và model tương ứng cho phân tích thật | Worker dùng http://host.docker.internal:11434, model qwen2.5:1.5b; GET /api/tags từ worker trả URLError. Ollama host chỉ được xác nhận lắng nghe 127.0.0.1:11434 và model có mặt qua localhost. Chưa xác lập đường QA an toàn từ worker. | BLOCKED | ENV-001 | ~/.local/state/metalift/qa/QA-20261228-232823/fix/qa-regression.md |
| M11 | §8.9 | Đầu gửi FCM | Ops | Hai đầu cấu hình riêng cho QA, không gửi ra người thật | FCM_SERVICE_ACCOUNT_JSON không có trong worker QA; chưa đối chiếu Firebase project của client, không gửi FCM thật. | IN_PROGRESS | N/A | ~/.local/state/metalift/qa/QA-20261228-232823/fix/qa-regression.md |
| M12 | §4.2 | Android thật | Ops | Trạng thái device, máy vật lý, biết model, OS và múi giờ | NOT_VERIFIED | NOT_TESTED | N/A | N/A |
| M13 | §4.2 | Bản APK QA | Ops | Đúng gói .qa, chữ ký tương thích, giữ nguyên dữ liệu và gói chính | NOT_VERIFIED | NOT_TESTED | N/A | N/A |
| M14 | §4.2 | Kết nối từ APK | Ops | Đích cấu hình là QA, không lẫn host thật, lên màn đăng nhập | NOT_VERIFIED | NOT_TESTED | N/A | N/A |
| M15 | §4.2 | Khả năng điều khiển | Ops | Quan sát, nhập và lấy được bằng chứng an toàn bằng ít nhất một đường UI | NOT_VERIFIED | NOT_TESTED | N/A | N/A |
| S01 | §6 | Dữ liệu đầu vào | Ops | Dữ liệu tổng hợp riêng, file mở được, mẫu ACTIVE đủ hai loại | NOT_VERIFIED | NOT_TESTED | N/A | N/A |

### Tài khoản và phân quyền

| Test ID | BD Reference | Chức năng | Vai trò | Kết quả mong đợi | Kết quả thực tế | Status | Issue ID | Evidence |
| --- | --- | --- | --- | --- | --- | --- | --- | --- |
| R01 | §5 | Admin QA | Ops | Có một Admin QA hợp lệ, cấm reset tài khoản cũ | NOT_VERIFIED | NOT_TESTED | N/A | N/A |
| R02 | §5, AU01 | Phiên Admin | AD | A08 hiện đúng vai trò, đúng server, không lộ dữ liệu bí mật | NOT_VERIFIED | NOT_TESTED | N/A | N/A |
| R03 | §8.9 | Kết thúc phiên | AD | Trở về đăng nhập, không mở lại trang quản trị | NOT_VERIFIED | NOT_TESTED | N/A | N/A |
| X17 | §8.9 | Mã mời sai | Guest | Không đọc được luồng hoặc bí mật | NOT_VERIFIED | NOT_TESTED | N/A | N/A |
| R04 | §8.9 | Từ chối đăng nhập sai | AD | Không mở workspace, báo lỗi an toàn | NOT_VERIFIED | NOT_TESTED | N/A | N/A |
| R05 | §8.9 | Nhớ đăng nhập | AD | Trở lại đúng Admin qua phiên hợp lệ | NOT_VERIFIED | NOT_TESTED | N/A | N/A |
| R06 | §5, AD28 | Mở tạo nhân sự | AD | Mở được form tạo nhân sự trong app với quyền GLOBAL | NOT_VERIFIED | NOT_TESTED | N/A | N/A |
| R07 | §5, AD28 | Validation nhân viên | AD | Từng lỗi được báo, chưa phát sinh tài khoản | NOT_VERIFIED | NOT_TESTED | N/A | N/A |
| NEW-SA | §5, AD28 | Tài khoản SA | AD | Đúng một nhân viên hoạt động, vai trò SALE | NOT_VERIFIED | NOT_TESTED | N/A | N/A |
| IN-SA | §5, AU01 | Đăng nhập SA | SA | Đúng workspace SALE, không thấy phiên Admin | NOT_VERIFIED | NOT_TESTED | N/A | N/A |
| NEW-SB | §5, AD28 | Tài khoản SB | AD | Đúng một nhân viên hoạt động, vai trò SALE | NOT_VERIFIED | NOT_TESTED | N/A | N/A |
| IN-SB | §5, AU01 | Đăng nhập SB | SB | Đúng workspace SALE, không thấy phiên Admin | NOT_VERIFIED | NOT_TESTED | N/A | N/A |
| NEW-KA | §5, AD28 | Tài khoản KA | AD | Đúng một nhân viên hoạt động, vai trò TECHNICIAN | NOT_VERIFIED | NOT_TESTED | N/A | N/A |
| IN-KA | §5, AU01 | Đăng nhập KA | KA | Đúng workspace TECHNICIAN, không thấy phiên Admin | NOT_VERIFIED | NOT_TESTED | N/A | N/A |
| NEW-KB | §5, AD28 | Tài khoản KB | AD | Đúng một nhân viên hoạt động, vai trò TECHNICIAN | NOT_VERIFIED | NOT_TESTED | N/A | N/A |
| IN-KB | §5, AU01 | Đăng nhập KB | KB | Đúng workspace TECHNICIAN, không thấy phiên Admin | NOT_VERIFIED | NOT_TESTED | N/A | N/A |
| NEW-TP | §5, AD28 | Tài khoản TP | AD | Đúng một nhân viên hoạt động, vai trò TECHNICIAN | NOT_VERIFIED | NOT_TESTED | N/A | N/A |
| IN-TP | §5, AU01 | Đăng nhập TP | TP | Đúng workspace TECHNICIAN, không thấy phiên Admin | NOT_VERIFIED | NOT_TESTED | N/A | N/A |
| NEW-KT | §5, AD28 | Tài khoản KT | AD | Đúng một nhân viên hoạt động, vai trò TECHNICIAN | NOT_VERIFIED | NOT_TESTED | N/A | N/A |
| IN-KT | §5, AU01 | Đăng nhập KT | KT | Đúng workspace TECHNICIAN, không thấy phiên Admin | NOT_VERIFIED | NOT_TESTED | N/A | N/A |
| NEW-VT | §5, AD28 | Tài khoản VT | AD | Đúng một nhân viên hoạt động, vai trò TECHNICIAN | NOT_VERIFIED | NOT_TESTED | N/A | N/A |
| IN-VT | §5, AU01 | Đăng nhập VT | VT | Đúng workspace TECHNICIAN, không thấy phiên Admin | NOT_VERIFIED | NOT_TESTED | N/A | N/A |
| NEW-BT | §5, AD28 | Tài khoản BT | AD | Đúng một nhân viên hoạt động, vai trò TECHNICIAN | NOT_VERIFIED | NOT_TESTED | N/A | N/A |
| IN-BT | §5, AU01 | Đăng nhập BT | BT | Đúng workspace TECHNICIAN, không thấy phiên Admin | NOT_VERIFIED | NOT_TESTED | N/A | N/A |
| GR-TP | QT §4 | Chức trách TP | AD | Chỉ cấp đúng chức trách đang chọn | NOT_VERIFIED | NOT_TESTED | N/A | N/A |
| SELF-TP | QT §4 | Nhận chức trách TP | TP | Phiên đúng Trưởng phòng Kỹ thuật, danh sách rỗng hợp lệ nếu chưa có site | NOT_VERIFIED | NOT_TESTED | N/A | N/A |
| GR-KT | QT §4 | Chức trách KT | AD | Chỉ cấp đúng chức trách đang chọn | NOT_VERIFIED | NOT_TESTED | N/A | N/A |
| SELF-KT | QT §4 | Nhận chức trách KT | KT | Phiên đúng Kế toán, danh sách rỗng hợp lệ nếu chưa có site | NOT_VERIFIED | NOT_TESTED | N/A | N/A |
| GR-VT | QT §4 | Chức trách VT | AD | Chỉ cấp đúng chức trách đang chọn | NOT_VERIFIED | NOT_TESTED | N/A | N/A |
| SELF-VT | QT §4 | Nhận chức trách VT | VT | Phiên đúng Phụ trách vật tư, danh sách rỗng hợp lệ nếu chưa có site | NOT_VERIFIED | NOT_TESTED | N/A | N/A |
| GR-BT | QT §4 | Chức trách BT | AD | Chỉ cấp đúng chức trách đang chọn | NOT_VERIFIED | NOT_TESTED | N/A | N/A |
| SELF-BT | QT §4 | Nhận chức trách BT | BT | Phiên đúng Phòng Bảo trì, danh sách rỗng hợp lệ nếu chưa có site | NOT_VERIFIED | NOT_TESTED | N/A | N/A |
| R08 | §5 | Trùng nhân viên | AD | Từ chối trùng, không nhân đôi | NOT_VERIFIED | NOT_TESTED | N/A | N/A |
| R09 | §8.9 | Thu hồi chức trách | AD | Mất quyền tương ứng, không ảnh hưởng TP | NOT_VERIFIED | NOT_TESTED | N/A | N/A |
| R10 | §8.9 | Cấp lại chức trách | AD | Có đúng một chức trách Vật tư hiệu lực | NOT_VERIFIED | NOT_TESTED | N/A | N/A |
| A-CHEO | REQ-X01 | Cách ly Sale · A | SB | Không lộ hồ sơ hoặc lịch sử giữa hai Sale độc lập | Chưa chạy; phiên E2E dừng tại M10 / ENV-001 theo quy tắc dừng toàn cục. | NOT_TESTED | N/A | N/A |
| X26 | REQ-X01 | Kiểm soát truy cập qua server | SB | Không trả dữ liệu SA cho SB. Ẩn nút chỉ chứng minh UI | Chưa chạy; phiên E2E dừng tại M10 / ENV-001 theo quy tắc dừng toàn cục. | NOT_TESTED | N/A | N/A |
| B-CHEO | REQ-X01 | Cách ly Sale · B | SA | Không lộ hồ sơ hoặc lịch sử giữa hai Sale độc lập | Chưa chạy; phiên E2E dừng tại M10 / ENV-001 theo quy tắc dừng toàn cục. | NOT_TESTED | N/A | N/A |
| A-INV | BD C.1 | Hết quyền lời mời · A | Guest | Lời mời cũ không đọc được hội thoại sau chuyển đổi | Chưa chạy; phiên E2E dừng tại M10 / ENV-001 theo quy tắc dừng toàn cục. | NOT_TESTED | N/A | N/A |
| B-INV | BD C.1 | Hết quyền lời mời · B | Guest | Lời mời cũ không đọc được hội thoại sau chuyển đổi | Chưa chạy; phiên E2E dừng tại M10 / ENV-001 theo quy tắc dừng toàn cục. | NOT_TESTED | N/A | N/A |
| X06 | REQ-X01 | Cách ly chủ nhà | CA | CA chỉ có dữ liệu A | Chưa chạy; phiên E2E dừng tại M10 / ENV-001 theo quy tắc dừng toàn cục. | NOT_TESTED | N/A | N/A |
| X07 | REQ-X01 | Cách ly kỹ thuật | KB | KB chưa có chức trách mở rộng chỉ thấy B | Chưa chạy; phiên E2E dừng tại M10 / ENV-001 theo quy tắc dừng toàn cục. | NOT_TESTED | N/A | N/A |
| X08 | REQ-X01 | Bảo vệ thao tác nội bộ | CB | Không có hành động nội bộ, việc nội bộ không lộ | Chưa chạy; phiên E2E dừng tại M10 / ENV-001 theo quy tắc dừng toàn cục. | NOT_TESTED | N/A | N/A |

### Tiếp nhận khách hàng

| Test ID | BD Reference | Chức năng | Vai trò | Kết quả mong đợi | Kết quả thực tế | Status | Issue ID | Evidence |
| --- | --- | --- | --- | --- | --- | --- | --- | --- |
| A01 | BD A, UC-A01 | Mẫu Excel | AD | Sheet Lead, hàng đầu đúng 6 tên, không có PII | NOT_VERIFIED | NOT_TESTED | N/A | N/A |
| A02 | BD A | Excel sai cấu trúc | AD | Báo thiếu fullName, không nhập dòng | NOT_VERIFIED | NOT_TESTED | N/A | N/A |
| A03 | BD A | Giới hạn Excel | AD | Báo giới hạn 500, không nhập | NOT_VERIFIED | NOT_TESTED | N/A | N/A |
| A04 | BD A | Chặn dòng sai | AD | Chỉ rõ dòng tuổi 121, chưa gửi cả lô | NOT_VERIFIED | NOT_TESTED | N/A | N/A |
| A05 | BD A | Nhập Lead A | AD | Một Lead A chưa phân công | NOT_VERIFIED | NOT_TESTED | N/A | N/A |
| A06 | BD A | Xem trước Lead B | AD | Hiện B, L và D, giữ đúng dấu và số, bỏ dòng trắng | NOT_VERIFIED | NOT_TESTED | N/A | N/A |
| A07 | BD A | Nhập và chống trùng | AD | B và L tạo đúng một lần, D trùng B, chưa phân công | NOT_VERIFIED | NOT_TESTED | N/A | N/A |
| A08 | BD A | Nhập lại file | AD | Không thêm Lead, ba dòng trùng | NOT_VERIFIED | NOT_TESTED | N/A | N/A |
| A09 | BD A | Validation thủ công | AD | Từng lỗi chặn lưu đúng trường | NOT_VERIFIED | NOT_TESTED | N/A | N/A |
| A10 | BD A | Dòng sai ở server | AD | Số qua kiểm tra độ dài nhưng sai định dạng bị đánh INVALID | NOT_VERIFIED | NOT_TESTED | N/A | N/A |
| A11 | BD A | Phân loại ban đầu | AD | Phân loại ban đầu UNKNOWN được giữ | NOT_VERIFIED | NOT_TESTED | N/A | N/A |
| A12 | BD A | Sale tự ghi Lead | SA | Tạo một Lead đúng Sale nếu UI cho phép | NOT_VERIFIED | NOT_TESTED | N/A | N/A |
| A-GIAO | BD A, AD55 | Giao Sale · A | AD | Giao đúng 1 Lead, biến mất khỏi hàng chưa giao | Chưa chạy; phiên E2E dừng tại M10 / ENV-001 theo quy tắc dừng toàn cục. | NOT_TESTED | N/A | N/A |
| A-NHAN | BD A | Nhận Lead · A | SA | Đúng sáu trường tiếp nhận của Admin và đúng Sale | Chưa chạy; phiên E2E dừng tại M10 / ENV-001 theo quy tắc dừng toàn cục. | NOT_TESTED | N/A | N/A |
| B-GIAO | BD A, AD55 | Giao Sale · B | AD | Giao đúng 1 Lead, biến mất khỏi hàng chưa giao | Chưa chạy; phiên E2E dừng tại M10 / ENV-001 theo quy tắc dừng toàn cục. | NOT_TESTED | N/A | N/A |
| B-NHAN | BD A | Nhận Lead · B | SB | Đúng sáu trường tiếp nhận của Admin và đúng Sale | Chưa chạy; phiên E2E dừng tại M10 / ENV-001 theo quy tắc dừng toàn cục. | NOT_TESTED | N/A | N/A |
| L01 | BD A | Giao Lead L | AD | Một Lead L cho SB, B không đổi | Chưa chạy; phiên E2E dừng tại M10 / ENV-001 theo quy tắc dừng toàn cục. | NOT_TESTED | N/A | N/A |

### Chăm sóc khách hàng

| Test ID | BD Reference | Chức năng | Vai trò | Kết quả mong đợi | Kết quả thực tế | Status | Issue ID | Evidence |
| --- | --- | --- | --- | --- | --- | --- | --- | --- |
| A-MOI | BD B.1 | Mời khách · A | SA | Có lời mời cho đúng Lead | Chưa chạy; phiên E2E dừng tại M10 / ENV-001 theo quy tắc dừng toàn cục. | NOT_TESTED | N/A | N/A |
| A-GUI | BD B.1 | Nhắn khách · A | SA | Hiển thị một tin đi, đúng nội dung | Chưa chạy; phiên E2E dừng tại M10 / ENV-001 theo quy tắc dừng toàn cục. | NOT_TESTED | N/A | N/A |
| A-GUEST | BD B.1 | Trò chuyện trước ký · A | Guest | Chỉ mở hội thoại tương ứng, thấy lời chào | Chưa chạy; phiên E2E dừng tại M10 / ENV-001 theo quy tắc dừng toàn cục. | NOT_TESTED | N/A | N/A |
| A-TRA | BD B.1 | Khách phản hồi · A | Guest | Tin xuất hiện một lần, không thấy hội thoại khác | Chưa chạy; phiên E2E dừng tại M10 / ENV-001 theo quy tắc dừng toàn cục. | NOT_TESTED | N/A | N/A |
| A-SU | BD B.1 | Nhận phản hồi · A | SA | Nhận nguyên văn phản hồi của khách | Chưa chạy; phiên E2E dừng tại M10 / ENV-001 theo quy tắc dừng toàn cục. | NOT_TESTED | N/A | N/A |
| A-TV | BD B.1 | Ghi nhận chăm sóc · A | SA | Hội thoại được lưu và truy lại đúng hồ sơ | Chưa chạy; phiên E2E dừng tại M10 / ENV-001 theo quy tắc dừng toàn cục. | NOT_TESTED | N/A | N/A |
| A-LS | BD B.1 | Lịch sử sau mở lại · A | SA | Không mất tin, không nhân đôi bản ghi | Chưa chạy; phiên E2E dừng tại M10 / ENV-001 theo quy tắc dừng toàn cục. | NOT_TESTED | N/A | N/A |
| A-CAPNHAT | BD B.1 | Cập nhật trạng thái · A | SA | Hiện đúng giá trị và lịch sử, tách đánh giá AI | Chưa chạy; phiên E2E dừng tại M10 / ENV-001 theo quy tắc dừng toàn cục. | NOT_TESTED | N/A | N/A |
| A-HEN | BD B.1 | Lịch liên hệ · A | SA | Lịch tương lai gắn đúng Lead và Sale | Chưa chạy; phiên E2E dừng tại M10 / ENV-001 theo quy tắc dừng toàn cục. | NOT_TESTED | N/A | N/A |
| A-GAP | BD B.1 | Lịch gặp · A | SA | Đúng ngày giờ, người tham gia và Lead, tách hẹn ký | Chưa chạy; phiên E2E dừng tại M10 / ENV-001 theo quy tắc dừng toàn cục. | NOT_TESTED | N/A | N/A |
| A-GS | BD B.1 | Giám sát Sale · A | AD | Đúng nhân sự, đúng trao đổi theo quyền | Chưa chạy; phiên E2E dừng tại M10 / ENV-001 theo quy tắc dừng toàn cục. | NOT_TESTED | N/A | N/A |
| B-MOI | BD B.1 | Mời khách · B | SB | Có lời mời cho đúng Lead | Chưa chạy; phiên E2E dừng tại M10 / ENV-001 theo quy tắc dừng toàn cục. | NOT_TESTED | N/A | N/A |
| B-GUI | BD B.1 | Nhắn khách · B | SB | Hiển thị một tin đi, đúng nội dung | Chưa chạy; phiên E2E dừng tại M10 / ENV-001 theo quy tắc dừng toàn cục. | NOT_TESTED | N/A | N/A |
| B-GUEST | BD B.1 | Trò chuyện trước ký · B | Guest | Chỉ mở hội thoại tương ứng, thấy lời chào | Chưa chạy; phiên E2E dừng tại M10 / ENV-001 theo quy tắc dừng toàn cục. | NOT_TESTED | N/A | N/A |
| B-TRA | BD B.1 | Khách phản hồi · B | Guest | Tin xuất hiện một lần, không thấy hội thoại khác | Chưa chạy; phiên E2E dừng tại M10 / ENV-001 theo quy tắc dừng toàn cục. | NOT_TESTED | N/A | N/A |
| B-SU | BD B.1 | Nhận phản hồi · B | SB | Nhận nguyên văn phản hồi của khách | Chưa chạy; phiên E2E dừng tại M10 / ENV-001 theo quy tắc dừng toàn cục. | NOT_TESTED | N/A | N/A |
| B-TV | BD B.1 | Ghi nhận chăm sóc · B | SB | Hội thoại được lưu và truy lại đúng hồ sơ | Chưa chạy; phiên E2E dừng tại M10 / ENV-001 theo quy tắc dừng toàn cục. | NOT_TESTED | N/A | N/A |
| B-LS | BD B.1 | Lịch sử sau mở lại · B | SB | Không mất tin, không nhân đôi bản ghi | Chưa chạy; phiên E2E dừng tại M10 / ENV-001 theo quy tắc dừng toàn cục. | NOT_TESTED | N/A | N/A |
| B-CAPNHAT | BD B.1 | Cập nhật trạng thái · B | SB | Hiện đúng giá trị và lịch sử, tách đánh giá AI | Chưa chạy; phiên E2E dừng tại M10 / ENV-001 theo quy tắc dừng toàn cục. | NOT_TESTED | N/A | N/A |
| B-HEN | BD B.1 | Lịch liên hệ · B | SB | Lịch tương lai gắn đúng Lead và Sale | Chưa chạy; phiên E2E dừng tại M10 / ENV-001 theo quy tắc dừng toàn cục. | NOT_TESTED | N/A | N/A |
| B-GAP | BD B.1 | Lịch gặp · B | SB | Đúng ngày giờ, người tham gia và Lead, tách hẹn ký | Chưa chạy; phiên E2E dừng tại M10 / ENV-001 theo quy tắc dừng toàn cục. | NOT_TESTED | N/A | N/A |
| B-GS | BD B.1 | Giám sát Sale · B | AD | Đúng nhân sự, đúng trao đổi theo quyền | Chưa chạy; phiên E2E dừng tại M10 / ENV-001 theo quy tắc dừng toàn cục. | NOT_TESTED | N/A | N/A |
| B01 | BD B.1 | Bàn giao gọi điện | SA | Đúng đích hoặc thông báo chưa hỗ trợ | Chưa chạy; phiên E2E dừng tại M10 / ENV-001 theo quy tắc dừng toàn cục. | NOT_TESTED | N/A | N/A |
| B02 | BD B.1 | Lưu bằng chứng gọi | SA | Có bản ghi tương tác gắn đúng Lead nếu có thực hiện | Chưa chạy; phiên E2E dừng tại M10 / ENV-001 theo quy tắc dừng toàn cục. | NOT_TESTED | N/A | N/A |
| B03 | Skill §4 | Tổng đài riêng | Ops | Ngoại lệ giới hạn ở tổng đài riêng | NOT_VERIFIED | NOT_TESTED | N/A | N/A |

### Hợp đồng

| Test ID | BD Reference | Chức năng | Vai trò | Kết quả mong đợi | Kết quả thực tế | Status | Issue ID | Evidence |
| --- | --- | --- | --- | --- | --- | --- | --- | --- |
| L02 | BD B.5 | Yêu cầu phụ | SB | Đúng Lead L có yêu cầu chờ | Chưa chạy; phiên E2E dừng tại M10 / ENV-001 theo quy tắc dừng toàn cục. | NOT_TESTED | N/A | N/A |
| C00 | BD B.5 | Từ chối hợp đồng phụ | AD | Hồ sơ từ chối không sinh hợp đồng ký | Chưa chạy; phiên E2E dừng tại M10 / ENV-001 theo quy tắc dừng toàn cục. | NOT_TESTED | N/A | N/A |
| L03 | BD B.5 | Từ chối không thể ký | SB | Không cho ký, không sinh Customer, còn xem chăm sóc | Chưa chạy; phiên E2E dừng tại M10 / ENV-001 theo quy tắc dừng toàn cục. | NOT_TESTED | N/A | N/A |
| A-BAD | BD B.5 | Sai CCCD · A | SA | Bị từ chối, không có yêu cầu mới | Chưa chạy; phiên E2E dừng tại M10 / ENV-001 theo quy tắc dừng toàn cục. | NOT_TESTED | N/A | N/A |
| A-YC | BD B.5 | Yêu cầu hợp đồng · A | SA | Yêu cầu mới đúng Lead, chờ Admin | Chưa chạy; phiên E2E dừng tại M10 / ENV-001 theo quy tắc dừng toàn cục. | NOT_TESTED | N/A | N/A |
| A-CHUA | BD B.5 | Chặn ký sớm · A | SA | Chưa thể tạo lịch | Chưa chạy; phiên E2E dừng tại M10 / ENV-001 theo quy tắc dừng toàn cục. | NOT_TESTED | N/A | N/A |
| A-DUYET | BD B.5 | Duyệt yêu cầu · A | AD | Đúng hồ sơ được duyệt một lần | Chưa chạy; phiên E2E dừng tại M10 / ENV-001 theo quy tắc dừng toàn cục. | NOT_TESTED | N/A | N/A |
| A-KQ | BD B.5 | Kết quả duyệt · A | SA | Hiện APPROVED cho đúng mã | Chưa chạy; phiên E2E dừng tại M10 / ENV-001 theo quy tắc dừng toàn cục. | NOT_TESTED | N/A | N/A |
| A-LICH | BD B.5 | Ngày ký · A | SA | Một lịch SCHEDULED, đúng ngày và hợp đồng | Chưa chạy; phiên E2E dừng tại M10 / ENV-001 theo quy tắc dừng toàn cục. | NOT_TESTED | N/A | N/A |
| A-THIEU | BD B.5 | Chặn ký thiếu ảnh · A | SA | Từ chối, chưa chuyển đổi khách | Chưa chạy; phiên E2E dừng tại M10 / ENV-001 theo quy tắc dừng toàn cục. | NOT_TESTED | N/A | N/A |
| A-ANH | BD B.5 | Minh chứng ký · A | SA | Ảnh cuối hiện trong xem trước | Chưa chạy; phiên E2E dừng tại M10 / ENV-001 theo quy tắc dừng toàn cục. | NOT_TESTED | N/A | N/A |
| A-KY | BD B.5 | Xác nhận ký · A | SA | Chỉ một lần ký, hợp đồng SIGNED và dự án duy nhất | Chưa chạy; phiên E2E dừng tại M10 / ENV-001 theo quy tắc dừng toàn cục. | NOT_TESTED | N/A | N/A |
| A-NHATKY | BD B.5 | Nhật ký phía Admin · A | AD | Ngày, nhân viên và bằng chứng được phép khớp Sale | Chưa chạy; phiên E2E dừng tại M10 / ENV-001 theo quy tắc dừng toàn cục. | NOT_TESTED | N/A | N/A |
| A-CHU | BD C.1 | Tạo tài khoản chủ nhà · A | SA | Một chủ nhà gắn đúng project, có định danh ban đầu | Chưa chạy; phiên E2E dừng tại M10 / ENV-001 theo quy tắc dừng toàn cục. | NOT_TESTED | N/A | N/A |
| A-SOM | BD C.1 | Bàn giao trước xác nhận · A | SA | Bị chặn, không vào hàng đợi | Chưa chạy; phiên E2E dừng tại M10 / ENV-001 theo quy tắc dừng toàn cục. | NOT_TESTED | N/A | N/A |
| A-DAU | BD C.1 | Lần đầu đăng nhập · A | CA | Chỉ tới Đổi mật khẩu lần đầu | Chưa chạy; phiên E2E dừng tại M10 / ENV-001 theo quy tắc dừng toàn cục. | NOT_TESTED | N/A | N/A |
| A-DOI | BD C.1 | Đổi mật khẩu · A | CA | Đổi thành công, mở đúng G01 | Chưa chạy; phiên E2E dừng tại M10 / ENV-001 theo quy tắc dừng toàn cục. | NOT_TESTED | N/A | N/A |
| A-SDT | BD C.1 | Đăng nhập lại bằng số · A | CA | Đúng khách và đúng dự án | Chưa chạy; phiên E2E dừng tại M10 / ENV-001 theo quy tắc dừng toàn cục. | NOT_TESTED | N/A | N/A |
| A-DC | BD C.1 | Chốt địa chỉ · A | CA | Địa chỉ đã xác nhận đúng dự án | Chưa chạy; phiên E2E dừng tại M10 / ENV-001 theo quy tắc dừng toàn cục. | NOT_TESTED | N/A | N/A |
| A-BG | BD C.1 | Gửi hồ sơ · A | SA | Một yêu cầu tới Admin, bắt đầu hỗ trợ | Chưa chạy; phiên E2E dừng tại M10 / ENV-001 theo quy tắc dừng toàn cục. | NOT_TESTED | N/A | N/A |
| A-XEM | BD C.1 | Tiếp nhận · A | AD | Thấy thông tin cần phân công và đúng chủ nhà | Chưa chạy; phiên E2E dừng tại M10 / ENV-001 theo quy tắc dừng toàn cục. | NOT_TESTED | N/A | N/A |
| A-PC | BD C.2 | Phân công dự án · A | AD | Đúng một KT active, gắn mẫu cho project | Chưa chạy; phiên E2E dừng tại M10 / ENV-001 theo quy tắc dừng toàn cục. | NOT_TESTED | N/A | N/A |
| B-BAD | BD B.5 | Sai CCCD · B | SB | Bị từ chối, không có yêu cầu mới | Chưa chạy; phiên E2E dừng tại M10 / ENV-001 theo quy tắc dừng toàn cục. | NOT_TESTED | N/A | N/A |
| B-YC | BD B.5 | Yêu cầu hợp đồng · B | SB | Yêu cầu mới đúng Lead, chờ Admin | Chưa chạy; phiên E2E dừng tại M10 / ENV-001 theo quy tắc dừng toàn cục. | NOT_TESTED | N/A | N/A |
| B-CHUA | BD B.5 | Chặn ký sớm · B | SB | Chưa thể tạo lịch | Chưa chạy; phiên E2E dừng tại M10 / ENV-001 theo quy tắc dừng toàn cục. | NOT_TESTED | N/A | N/A |
| B-DUYET | BD B.5 | Duyệt yêu cầu · B | AD | Đúng hồ sơ được duyệt một lần | Chưa chạy; phiên E2E dừng tại M10 / ENV-001 theo quy tắc dừng toàn cục. | NOT_TESTED | N/A | N/A |
| B-KQ | BD B.5 | Kết quả duyệt · B | SB | Hiện APPROVED cho đúng mã | Chưa chạy; phiên E2E dừng tại M10 / ENV-001 theo quy tắc dừng toàn cục. | NOT_TESTED | N/A | N/A |
| B-LICH | BD B.5 | Ngày ký · B | SB | Một lịch SCHEDULED, đúng ngày và hợp đồng | Chưa chạy; phiên E2E dừng tại M10 / ENV-001 theo quy tắc dừng toàn cục. | NOT_TESTED | N/A | N/A |
| B-THIEU | BD B.5 | Chặn ký thiếu ảnh · B | SB | Từ chối, chưa chuyển đổi khách | Chưa chạy; phiên E2E dừng tại M10 / ENV-001 theo quy tắc dừng toàn cục. | NOT_TESTED | N/A | N/A |
| B-ANH | BD B.5 | Minh chứng ký · B | SB | Ảnh cuối hiện trong xem trước | Chưa chạy; phiên E2E dừng tại M10 / ENV-001 theo quy tắc dừng toàn cục. | NOT_TESTED | N/A | N/A |
| B-KY | BD B.5 | Xác nhận ký · B | SB | Chỉ một lần ký, hợp đồng SIGNED và dự án duy nhất | Chưa chạy; phiên E2E dừng tại M10 / ENV-001 theo quy tắc dừng toàn cục. | NOT_TESTED | N/A | N/A |
| B-NHATKY | BD B.5 | Nhật ký phía Admin · B | AD | Ngày, nhân viên và bằng chứng được phép khớp Sale | Chưa chạy; phiên E2E dừng tại M10 / ENV-001 theo quy tắc dừng toàn cục. | NOT_TESTED | N/A | N/A |
| B-CHU | BD C.1 | Tạo tài khoản chủ nhà · B | SB | Một chủ nhà gắn đúng project, có định danh ban đầu | Chưa chạy; phiên E2E dừng tại M10 / ENV-001 theo quy tắc dừng toàn cục. | NOT_TESTED | N/A | N/A |
| B-SOM | BD C.1 | Bàn giao trước xác nhận · B | SB | Bị chặn, không vào hàng đợi | Chưa chạy; phiên E2E dừng tại M10 / ENV-001 theo quy tắc dừng toàn cục. | NOT_TESTED | N/A | N/A |
| B-DAU | BD C.1 | Lần đầu đăng nhập · B | CB | Chỉ tới Đổi mật khẩu lần đầu | Chưa chạy; phiên E2E dừng tại M10 / ENV-001 theo quy tắc dừng toàn cục. | NOT_TESTED | N/A | N/A |
| B-DOI | BD C.1 | Đổi mật khẩu · B | CB | Đổi thành công, mở đúng G01 | Chưa chạy; phiên E2E dừng tại M10 / ENV-001 theo quy tắc dừng toàn cục. | NOT_TESTED | N/A | N/A |
| B-SDT | BD C.1 | Đăng nhập lại bằng số · B | CB | Đúng khách và đúng dự án | Chưa chạy; phiên E2E dừng tại M10 / ENV-001 theo quy tắc dừng toàn cục. | NOT_TESTED | N/A | N/A |
| B-DC | BD C.1 | Chốt địa chỉ · B | CB | Địa chỉ đã xác nhận đúng dự án | Chưa chạy; phiên E2E dừng tại M10 / ENV-001 theo quy tắc dừng toàn cục. | NOT_TESTED | N/A | N/A |
| B-BG | BD C.1 | Gửi hồ sơ · B | SB | Một yêu cầu tới Admin, bắt đầu hỗ trợ | Chưa chạy; phiên E2E dừng tại M10 / ENV-001 theo quy tắc dừng toàn cục. | NOT_TESTED | N/A | N/A |
| B-XEM | BD C.1 | Tiếp nhận · B | AD | Thấy thông tin cần phân công và đúng chủ nhà | Chưa chạy; phiên E2E dừng tại M10 / ENV-001 theo quy tắc dừng toàn cục. | NOT_TESTED | N/A | N/A |
| B-PC | BD C.2 | Phân công dự án · B | AD | Đúng một KT active, gắn mẫu cho project | Chưa chạy; phiên E2E dừng tại M10 / ENV-001 theo quy tắc dừng toàn cục. | NOT_TESTED | N/A | N/A |

### Khảo sát kỹ thuật

| Test ID | BD Reference | Chức năng | Vai trò | Kết quả mong đợi | Kết quả thực tế | Status | Issue ID | Evidence |
| --- | --- | --- | --- | --- | --- | --- | --- | --- |
| A-KT | BD C.3 | KT nhận việc · A | KA | Có đúng site, chủ nhà, mã dự án và lịch sử được phép | Chưa chạy; phiên E2E dừng tại M10 / ENV-001 theo quy tắc dừng toàn cục. | NOT_TESTED | N/A | N/A |
| B-KT | BD C.3 | KT nhận việc · B | KB | Có đúng site, chủ nhà, mã dự án và lịch sử được phép | Chưa chạy; phiên E2E dừng tại M10 / ENV-001 theo quy tắc dừng toàn cục. | NOT_TESTED | N/A | N/A |
| A-QUA | BD C.3–6 | Lịch sai thời điểm · A | KA | Không tạo lịch quá khứ | Chưa chạy; phiên E2E dừng tại M10 / ENV-001 theo quy tắc dừng toàn cục. | NOT_TESTED | N/A | N/A |
| A-KS | BD C.3–6 | Lịch khảo sát đầu · A | KA | Một INITIAL_SURVEY đúng giờ và đúng site | Chưa chạy; phiên E2E dừng tại M10 / ENV-001 theo quy tắc dừng toàn cục. | NOT_TESTED | N/A | N/A |
| A-HT | BD C.3–6 | Hỗ trợ trước liên hệ · A | SA | Còn theo dõi hỗ trợ của Sale | Chưa chạy; phiên E2E dừng tại M10 / ENV-001 theo quy tắc dừng toàn cục. | NOT_TESTED | N/A | N/A |
| A-LHE | BD C.3–6 | Thông tin kỹ thuật · A | CA | Đúng người từ A05 | Chưa chạy; phiên E2E dừng tại M10 / ENV-001 theo quy tắc dừng toàn cục. | NOT_TESTED | N/A | N/A |
| A-TIN | BD C.3–6 | Khách chủ động liên hệ · A | CA | Một tin vào đúng luồng kỹ thuật | Chưa chạy; phiên E2E dừng tại M10 / ENV-001 theo quy tắc dừng toàn cục. | NOT_TESTED | N/A | N/A |
| A-DAP | BD C.3–6 | Kỹ thuật trả lời · A | KA | Đúng tin hỏi, đúng luồng và một trả lời | Chưa chạy; phiên E2E dừng tại M10 / ENV-001 theo quy tắc dừng toàn cục. | NOT_TESTED | N/A | N/A |
| A-DOC | BD C.3–6 | Chủ nhà nhận trả lời · A | CA | Có trả lời của KT được giao | Chưa chạy; phiên E2E dừng tại M10 / ENV-001 theo quy tắc dừng toàn cục. | NOT_TESTED | N/A | N/A |
| A-GOI | BD C.3–6 | Liên hệ bằng gọi · A | CA | Đúng người, phân biệt dialer và gọi nội bộ | Chưa chạy; phiên E2E dừng tại M10 / ENV-001 theo quy tắc dừng toàn cục. | NOT_TESTED | N/A | N/A |
| A-GHIAM | BD C.5, OI-Q02 | Ghi âm có điều kiện · A | CA | Không ghi khi thiếu đồng ý, bản ghi hợp lệ đúng quyền | Chưa chạy; phiên E2E dừng tại M10 / ENV-001 theo quy tắc dừng toàn cục. | NOT_TESTED | N/A | N/A |
| A-KETNOI | BD C.3–6 | Kết thúc hỗ trợ · A | KA | Không kết thúc trước liên hệ, phản ánh kết nối nếu đã xác nhận | Chưa chạy; phiên E2E dừng tại M10 / ENV-001 theo quy tắc dừng toàn cục. | NOT_TESTED | N/A | N/A |
| A-VITRI | BD C.3–6 | Địa điểm khảo sát · A | KA | Tọa độ, địa chỉ đúng công trình | Chưa chạy; phiên E2E dừng tại M10 / ENV-001 theo quy tắc dừng toàn cục. | NOT_TESTED | N/A | N/A |
| A-DENDIEM | BD C.3–6 | Buổi ban đầu · A | KA | Một lượt gắn lịch, GPS ban đầu theo trạng thái NOT_REQUIRED của source | Chưa chạy; phiên E2E dừng tại M10 / ENV-001 theo quy tắc dừng toàn cục. | NOT_TESTED | N/A | N/A |
| A-HTR | BD C.3–6 | Hiện trạng ban đầu · A | KA | Có số đo kèm đơn vị, nhận xét và lượt đúng công trình | Chưa chạy; phiên E2E dừng tại M10 / ENV-001 theo quy tắc dừng toàn cục. | NOT_TESTED | N/A | N/A |
| A-DG0 | BD D.2, UC-D07 | Nhận xét khảo sát đầu · A | CA | Phản hồi gắn buổi và đúng KT nếu buổi đủ điều kiện | Chưa chạy; phiên E2E dừng tại M10 / ENV-001 theo quy tắc dừng toàn cục. | NOT_TESTED | N/A | N/A |
| A-GT | QT 01, BM-01 | Giá trị hợp đồng · A | SA | Tổng đúng 100 triệu cho hợp đồng vừa ký | Chưa chạy; phiên E2E dừng tại M10 / ENV-001 theo quy tắc dừng toàn cục. | NOT_TESTED | N/A | N/A |
| A-NOC | QT 01, BM-01 | Chưa xác nhận cọc · A | SA | Khoản mới đang chờ, chưa tính vào tổng xác nhận | Chưa chạy; phiên E2E dừng tại M10 / ENV-001 theo quy tắc dừng toàn cục. | NOT_TESTED | N/A | N/A |
| A-CHANCOC | QT 01, BM-01 | Chặn thiếu cọc · A | TP | Không vượt cổng cọc theo QT, ghi riêng điều kiện áp dụng ở source | Chưa chạy; phiên E2E dừng tại M10 / ENV-001 theo quy tắc dừng toàn cục. | NOT_TESTED | N/A | N/A |
| A-COC | QT 01, BM-01 | Xác nhận cọc · A | KT | Tổng đã nhận 30 triệu, không tính hai lần | Chưa chạy; phiên E2E dừng tại M10 / ENV-001 theo quy tắc dừng toàn cục. | NOT_TESTED | N/A | N/A |
| A-SITE | QT 01, BM-01 | Giao tại công trình · A | TP | Phân công site có lịch sử, khớp kỹ thuật dự án | Chưa chạy; phiên E2E dừng tại M10 / ENV-001 theo quy tắc dừng toàn cục. | NOT_TESTED | N/A | N/A |
| A-BM1 | QT 01, BM-01 | Tiếp nhận hồ sơ · A | SA | Bản lưu đúng nhánh, có thể bổ sung phần thiếu | Chưa chạy; phiên E2E dừng tại M10 / ENV-001 theo quy tắc dừng toàn cục. | NOT_TESTED | N/A | N/A |
| A-Q01 | QT 01–02 | Chốt tiếp nhận · A | SA | Chuyển sang 2, không mất BM-01, giữ được quyền bổ sung | Chưa chạy; phiên E2E dừng tại M10 / ENV-001 theo quy tắc dừng toàn cục. | NOT_TESTED | N/A | N/A |
| A-HDAN | QT 01–02 | Hồ sơ PIT · A | KA | Bản mới giữ thông tin cũ, chứng cứ đúng site | Chưa chạy; phiên E2E dừng tại M10 / ENV-001 theo quy tắc dừng toàn cục. | NOT_TESTED | N/A | N/A |
| A-NOXD | QT 01–02 | Thiếu xác nhận XD · A | KA | Vẫn ở 2, chỉ dẫn rõ lý do | Chưa chạy; phiên E2E dừng tại M10 / ENV-001 theo quy tắc dừng toàn cục. | NOT_TESTED | N/A | N/A |
| A-XD | QT 01–02 | Lưu hướng dẫn · A | KA | Đúng người nhận, có minh chứng và xác nhận, không suy từ cờ chọn | Chưa chạy; phiên E2E dừng tại M10 / ENV-001 theo quy tắc dừng toàn cục. | NOT_TESTED | N/A | N/A |
| A-Q02 | QT 01–02 | Chốt hướng dẫn · A | KA | Chuyển 3, lưu vết người thực hiện | Chưa chạy; phiên E2E dừng tại M10 / ENV-001 theo quy tắc dừng toàn cục. | NOT_TESTED | N/A | N/A |
| B-QUA | BD C.3–6 | Lịch sai thời điểm · B | KB | Không tạo lịch quá khứ | Chưa chạy; phiên E2E dừng tại M10 / ENV-001 theo quy tắc dừng toàn cục. | NOT_TESTED | N/A | N/A |
| B-KS | BD C.3–6 | Lịch khảo sát đầu · B | KB | Một INITIAL_SURVEY đúng giờ và đúng site | Chưa chạy; phiên E2E dừng tại M10 / ENV-001 theo quy tắc dừng toàn cục. | NOT_TESTED | N/A | N/A |
| D01 | BD C.3, OI-Q07 | Yêu cầu đổi lịch | KB | Yêu cầu chờ xử lý, không âm thầm xóa lịch cũ | Chưa chạy; phiên E2E dừng tại M10 / ENV-001 theo quy tắc dừng toàn cục. | NOT_TESTED | N/A | N/A |
| D02 | BD C.3, OI-Q07 | Quyết định đổi | AD | Lịch thay thế đúng giờ, các bên cập nhật, không có nhắc cũ | Chưa chạy; phiên E2E dừng tại M10 / ENV-001 theo quy tắc dừng toàn cục. | NOT_TESTED | N/A | N/A |
| B-HT | BD C.3–6 | Hỗ trợ trước liên hệ · B | SB | Còn theo dõi hỗ trợ của Sale | Chưa chạy; phiên E2E dừng tại M10 / ENV-001 theo quy tắc dừng toàn cục. | NOT_TESTED | N/A | N/A |
| B-LHE | BD C.3–6 | Thông tin kỹ thuật · B | CB | Đúng người từ A05 | Chưa chạy; phiên E2E dừng tại M10 / ENV-001 theo quy tắc dừng toàn cục. | NOT_TESTED | N/A | N/A |
| B-TIN | BD C.3–6 | Khách chủ động liên hệ · B | CB | Một tin vào đúng luồng kỹ thuật | Chưa chạy; phiên E2E dừng tại M10 / ENV-001 theo quy tắc dừng toàn cục. | NOT_TESTED | N/A | N/A |
| B-DAP | BD C.3–6 | Kỹ thuật trả lời · B | KB | Đúng tin hỏi, đúng luồng và một trả lời | Chưa chạy; phiên E2E dừng tại M10 / ENV-001 theo quy tắc dừng toàn cục. | NOT_TESTED | N/A | N/A |
| B-DOC | BD C.3–6 | Chủ nhà nhận trả lời · B | CB | Có trả lời của KT được giao | Chưa chạy; phiên E2E dừng tại M10 / ENV-001 theo quy tắc dừng toàn cục. | NOT_TESTED | N/A | N/A |
| B-GOI | BD C.3–6 | Liên hệ bằng gọi · B | CB | Đúng người, phân biệt dialer và gọi nội bộ | Chưa chạy; phiên E2E dừng tại M10 / ENV-001 theo quy tắc dừng toàn cục. | NOT_TESTED | N/A | N/A |
| B-GHIAM | BD C.5, OI-Q02 | Ghi âm có điều kiện · B | CB | Không ghi khi thiếu đồng ý, bản ghi hợp lệ đúng quyền | Chưa chạy; phiên E2E dừng tại M10 / ENV-001 theo quy tắc dừng toàn cục. | NOT_TESTED | N/A | N/A |
| B-KETNOI | BD C.3–6 | Kết thúc hỗ trợ · B | KB | Không kết thúc trước liên hệ, phản ánh kết nối nếu đã xác nhận | Chưa chạy; phiên E2E dừng tại M10 / ENV-001 theo quy tắc dừng toàn cục. | NOT_TESTED | N/A | N/A |
| B-VITRI | BD C.3–6 | Địa điểm khảo sát · B | KB | Tọa độ, địa chỉ đúng công trình | Chưa chạy; phiên E2E dừng tại M10 / ENV-001 theo quy tắc dừng toàn cục. | NOT_TESTED | N/A | N/A |
| B-DENDIEM | BD C.3–6 | Buổi ban đầu · B | KB | Một lượt gắn lịch, GPS ban đầu theo trạng thái NOT_REQUIRED của source | Chưa chạy; phiên E2E dừng tại M10 / ENV-001 theo quy tắc dừng toàn cục. | NOT_TESTED | N/A | N/A |
| B-HTR | BD C.3–6 | Hiện trạng ban đầu · B | KB | Có số đo kèm đơn vị, nhận xét và lượt đúng công trình | Chưa chạy; phiên E2E dừng tại M10 / ENV-001 theo quy tắc dừng toàn cục. | NOT_TESTED | N/A | N/A |
| B-DG0 | BD D.2, UC-D07 | Nhận xét khảo sát đầu · B | CB | Phản hồi gắn buổi và đúng KT nếu buổi đủ điều kiện | Chưa chạy; phiên E2E dừng tại M10 / ENV-001 theo quy tắc dừng toàn cục. | NOT_TESTED | N/A | N/A |
| B-GT | QT 01, BM-01 | Giá trị hợp đồng · B | SB | Tổng đúng 100 triệu cho hợp đồng vừa ký | Chưa chạy; phiên E2E dừng tại M10 / ENV-001 theo quy tắc dừng toàn cục. | NOT_TESTED | N/A | N/A |
| B-NOC | QT 01, BM-01 | Chưa xác nhận cọc · B | SB | Khoản mới đang chờ, chưa tính vào tổng xác nhận | Chưa chạy; phiên E2E dừng tại M10 / ENV-001 theo quy tắc dừng toàn cục. | NOT_TESTED | N/A | N/A |
| B-CHANCOC | QT 01, BM-01 | Chặn thiếu cọc · B | TP | Không vượt cổng cọc theo QT, ghi riêng điều kiện áp dụng ở source | Chưa chạy; phiên E2E dừng tại M10 / ENV-001 theo quy tắc dừng toàn cục. | NOT_TESTED | N/A | N/A |
| B-COC | QT 01, BM-01 | Xác nhận cọc · B | KT | Tổng đã nhận 30 triệu, không tính hai lần | Chưa chạy; phiên E2E dừng tại M10 / ENV-001 theo quy tắc dừng toàn cục. | NOT_TESTED | N/A | N/A |
| B-SITE | QT 01, BM-01 | Giao tại công trình · B | TP | Phân công site có lịch sử, khớp kỹ thuật dự án | Chưa chạy; phiên E2E dừng tại M10 / ENV-001 theo quy tắc dừng toàn cục. | NOT_TESTED | N/A | N/A |
| B-BM1 | QT 01, BM-01 | Tiếp nhận hồ sơ · B | SB | Bản lưu đúng nhánh, có thể bổ sung phần thiếu | Chưa chạy; phiên E2E dừng tại M10 / ENV-001 theo quy tắc dừng toàn cục. | NOT_TESTED | N/A | N/A |
| B-CT | QT 01 | Nhà cải tạo · B | SB | Chặn lần thiếu, lưu được hai xác nhận có căn cứ | Chưa chạy; phiên E2E dừng tại M10 / ENV-001 theo quy tắc dừng toàn cục. | NOT_TESTED | N/A | N/A |
| B-Q01 | QT 01–02 | Chốt tiếp nhận · B | SB | Chuyển sang 2, không mất BM-01, giữ được quyền bổ sung | Chưa chạy; phiên E2E dừng tại M10 / ENV-001 theo quy tắc dừng toàn cục. | NOT_TESTED | N/A | N/A |
| B-HDAN | QT 01–02 | Hồ sơ PIT · B | KB | Bản mới giữ thông tin cũ, chứng cứ đúng site | Chưa chạy; phiên E2E dừng tại M10 / ENV-001 theo quy tắc dừng toàn cục. | NOT_TESTED | N/A | N/A |
| B-NOXD | QT 01–02 | Thiếu xác nhận XD · B | KB | Vẫn ở 2, chỉ dẫn rõ lý do | Chưa chạy; phiên E2E dừng tại M10 / ENV-001 theo quy tắc dừng toàn cục. | NOT_TESTED | N/A | N/A |
| B-XD | QT 01–02 | Lưu hướng dẫn · B | KB | Đúng người nhận, có minh chứng và xác nhận, không suy từ cờ chọn | Chưa chạy; phiên E2E dừng tại M10 / ENV-001 theo quy tắc dừng toàn cục. | NOT_TESTED | N/A | N/A |
| B-Q02 | QT 01–02 | Chốt hướng dẫn · B | KB | Chuyển 3, lưu vết người thực hiện | Chưa chạy; phiên E2E dừng tại M10 / ENV-001 theo quy tắc dừng toàn cục. | NOT_TESTED | N/A | N/A |
| X24 | BD D.3 | Lượt phát sinh | KA | Hỗ trợ phát sinh, không xóa hoặc tính thay lượt bắt buộc | Chưa chạy; phiên E2E dừng tại M10 / ENV-001 theo quy tắc dừng toàn cục. | NOT_TESTED | N/A | N/A |
| A-L1-DAT | BD D, QT 03 | L1 đặt lịch · A | KA | Một lịch mới đúng loại, lần trước vẫn tra được | Chưa chạy; phiên E2E dừng tại M10 / ENV-001 theo quy tắc dừng toàn cục. | NOT_TESTED | N/A | N/A |
| A-L1-MAP | BD D, QT 03 | L1 chỉ đường · A | KA | Đúng địa điểm đã chốt | Chưa chạy; phiên E2E dừng tại M10 / ENV-001 theo quy tắc dừng toàn cục. | NOT_TESTED | N/A | N/A |
| A-L1-GPS | BD D, QT 03 | L1 check-in · A | KA | Đúng lượt, GPS đạt điều kiện hoặc đi đường xét duyệt chính thức trước khi tiếp tục | Chưa chạy; phiên E2E dừng tại M10 / ENV-001 theo quy tắc dừng toàn cục. | NOT_TESTED | N/A | N/A |
| A-L1-HT | BD D, QT 03 | L1 hiện trạng · A | KA | Một hiện trạng đúng lượt đã công nhận | Chưa chạy; phiên E2E dừng tại M10 / ENV-001 theo quy tắc dừng toàn cục. | NOT_TESTED | N/A | N/A |
| A-L1-DGL | BD D.2, UC-D07 | L1 đánh giá ngoài thang · A | CA | Không nhận mức ngoài 1–5 | Chưa chạy; phiên E2E dừng tại M10 / ENV-001 theo quy tắc dừng toàn cục. | NOT_TESTED | N/A | N/A |
| A-L1-DG | BD D.2, UC-D07 | L1 đánh giá · A | CA | Phản hồi của chủ nhà gắn đúng người và buổi | Chưa chạy; phiên E2E dừng tại M10 / ENV-001 theo quy tắc dừng toàn cục. | NOT_TESTED | N/A | N/A |
| A-L1-FORM | BD D, QT 03 | L1 lưu biểu mẫu · A | KA | Giữ bản nhập và bằng chứng đúng lượt. Nếu chỉ nhận bản đủ điều kiện, giữ nháp tới khi đủ giờ | Chưa chạy; phiên E2E dừng tại M10 / ENV-001 theo quy tắc dừng toàn cục. | NOT_TESTED | N/A | N/A |
| A-L1-BAO | BD D, QT 03 | L1 khuyến cáo · A | SA | Tin đúng nhóm, site, bước và lượt | Chưa chạy; phiên E2E dừng tại M10 / ENV-001 theo quy tắc dừng toàn cục. | NOT_TESTED | N/A | N/A |
| A-L1-PS | BD D, QT 03 | L1 mở phát sinh · A | KA | Mở đúng vấn đề đang theo dõi | Chưa chạy; phiên E2E dừng tại M10 / ENV-001 theo quy tắc dừng toàn cục. | NOT_TESTED | N/A | N/A |
| A-L1-XET | BD D, QT 03 | L1 thiếu lần cảnh báo · A | TP | Lưu căn cứ và lịch sử quyết định, chưa có cảnh báo các lượt sau | Chưa chạy; phiên E2E dừng tại M10 / ENV-001 theo quy tắc dừng toàn cục. | NOT_TESTED | N/A | N/A |
| A-L1-71 | BD D, QT 03 | L1 biên 71 giờ · A | KA | Bước 3 không đóng trước 72 giờ | Chưa chạy; phiên E2E dừng tại M10 / ENV-001 theo quy tắc dừng toàn cục. | NOT_TESTED | N/A | N/A |
| A-L1-CHOT | BD D, QT 03 | L1 chốt bước 3 · A | KA | Sang bước 4, giữ mọi lượt trước | Chưa chạy; phiên E2E dừng tại M10 / ENV-001 theo quy tắc dừng toàn cục. | NOT_TESTED | N/A | N/A |
| A-T3-DAT | BD D, QT 04 | T3 đặt lịch · A | KA | Một lịch mới đúng loại, lần trước vẫn tra được | Chưa chạy; phiên E2E dừng tại M10 / ENV-001 theo quy tắc dừng toàn cục. | NOT_TESTED | N/A | N/A |
| A-T3-MAP | BD D, QT 04 | T3 chỉ đường · A | KA | Đúng địa điểm đã chốt | Chưa chạy; phiên E2E dừng tại M10 / ENV-001 theo quy tắc dừng toàn cục. | NOT_TESTED | N/A | N/A |
| A-T3-GPS | BD D, QT 04 | T3 check-in · A | KA | Đúng lượt, GPS đạt điều kiện hoặc đi đường xét duyệt chính thức trước khi tiếp tục | Chưa chạy; phiên E2E dừng tại M10 / ENV-001 theo quy tắc dừng toàn cục. | NOT_TESTED | N/A | N/A |
| A-T3-HT | BD D, QT 04 | T3 hiện trạng · A | KA | Một hiện trạng đúng lượt đã công nhận | Chưa chạy; phiên E2E dừng tại M10 / ENV-001 theo quy tắc dừng toàn cục. | NOT_TESTED | N/A | N/A |
| A-T3-DG | BD D.2, UC-D07 | T3 đánh giá · A | CA | Phản hồi của chủ nhà gắn đúng người và buổi | Chưa chạy; phiên E2E dừng tại M10 / ENV-001 theo quy tắc dừng toàn cục. | NOT_TESTED | N/A | N/A |
| A-T3-FORM | BD D, QT 04 | T3 lưu biểu mẫu · A | KA | Phiên bản hiện hành lưu đủ checklist và số đo từng tầng | Chưa chạy; phiên E2E dừng tại M10 / ENV-001 theo quy tắc dừng toàn cục. | NOT_TESTED | N/A | N/A |
| A-T3-BAO | BD D, QT 04 | T3 khuyến cáo · A | SA | Tin đúng nhóm, site, bước và lượt | Chưa chạy; phiên E2E dừng tại M10 / ENV-001 theo quy tắc dừng toàn cục. | NOT_TESTED | N/A | N/A |
| A-T3-THIEU | BD D, QT 04 | T3 thiếu lượt T5 · A | KA | Không chốt khi thiếu T5 | Chưa chạy; phiên E2E dừng tại M10 / ENV-001 theo quy tắc dừng toàn cục. | NOT_TESTED | N/A | N/A |
| A-T5-DAT | BD D, QT 04 | T5 đặt lịch · A | KA | Một lịch mới đúng loại, lần trước vẫn tra được | Chưa chạy; phiên E2E dừng tại M10 / ENV-001 theo quy tắc dừng toàn cục. | NOT_TESTED | N/A | N/A |
| A-T5-MAP | BD D, QT 04 | T5 chỉ đường · A | KA | Đúng địa điểm đã chốt | Chưa chạy; phiên E2E dừng tại M10 / ENV-001 theo quy tắc dừng toàn cục. | NOT_TESTED | N/A | N/A |
| A-T5-GPS | BD D, QT 04 | T5 check-in · A | KA | Đúng lượt, GPS đạt điều kiện hoặc đi đường xét duyệt chính thức trước khi tiếp tục | Chưa chạy; phiên E2E dừng tại M10 / ENV-001 theo quy tắc dừng toàn cục. | NOT_TESTED | N/A | N/A |
| A-T5-HT | BD D, QT 04 | T5 hiện trạng · A | KA | Một hiện trạng đúng lượt đã công nhận | Chưa chạy; phiên E2E dừng tại M10 / ENV-001 theo quy tắc dừng toàn cục. | NOT_TESTED | N/A | N/A |
| A-T5-DG | BD D.2, UC-D07 | T5 đánh giá · A | CA | Phản hồi của chủ nhà gắn đúng người và buổi | Chưa chạy; phiên E2E dừng tại M10 / ENV-001 theo quy tắc dừng toàn cục. | NOT_TESTED | N/A | N/A |
| A-T5-FORM | BD D, QT 04 | T5 lưu biểu mẫu · A | KA | Phiên bản hiện hành lưu đủ checklist và số đo từng tầng | Chưa chạy; phiên E2E dừng tại M10 / ENV-001 theo quy tắc dừng toàn cục. | NOT_TESTED | N/A | N/A |
| A-T5-BAO | BD D, QT 04 | T5 khuyến cáo · A | SA | Tin đúng nhóm, site, bước và lượt | Chưa chạy; phiên E2E dừng tại M10 / ENV-001 theo quy tắc dừng toàn cục. | NOT_TESTED | N/A | N/A |
| A-T5-CHOT | BD D, QT 04 | T5 chốt bước 4 · A | KA | Sang bước 5, giữ mọi lượt trước | Chưa chạy; phiên E2E dừng tại M10 / ENV-001 theo quy tắc dừng toàn cục. | NOT_TESTED | N/A | N/A |
| A-OH-DAT | BD D, QT 05 | OH đặt lịch · A | KA | Một lịch mới đúng loại, lần trước vẫn tra được | Chưa chạy; phiên E2E dừng tại M10 / ENV-001 theo quy tắc dừng toàn cục. | NOT_TESTED | N/A | N/A |
| A-OH-MAP | BD D, QT 05 | OH chỉ đường · A | KA | Đúng địa điểm đã chốt | Chưa chạy; phiên E2E dừng tại M10 / ENV-001 theo quy tắc dừng toàn cục. | NOT_TESTED | N/A | N/A |
| A-OH-GPS | BD D, QT 05 | OH check-in · A | KA | Đúng lượt, GPS đạt điều kiện hoặc đi đường xét duyệt chính thức trước khi tiếp tục | Chưa chạy; phiên E2E dừng tại M10 / ENV-001 theo quy tắc dừng toàn cục. | NOT_TESTED | N/A | N/A |
| A-OH-HT | BD D, QT 05 | OH hiện trạng · A | KA | Một hiện trạng đúng lượt đã công nhận | Chưa chạy; phiên E2E dừng tại M10 / ENV-001 theo quy tắc dừng toàn cục. | NOT_TESTED | N/A | N/A |
| A-OH-DG | BD D.2, UC-D07 | OH đánh giá · A | CA | Phản hồi của chủ nhà gắn đúng người và buổi | Chưa chạy; phiên E2E dừng tại M10 / ENV-001 theo quy tắc dừng toàn cục. | NOT_TESTED | N/A | N/A |
| A-OH-FORM | BD D, QT 05 | OH lưu biểu mẫu · A | KA | Phiên bản hiện hành lưu đủ checklist và số đo từng tầng | Chưa chạy; phiên E2E dừng tại M10 / ENV-001 theo quy tắc dừng toàn cục. | NOT_TESTED | N/A | N/A |
| A-OH-BAO | BD D, QT 05 | OH khuyến cáo · A | SA | Tin đúng nhóm, site, bước và lượt | Chưa chạy; phiên E2E dừng tại M10 / ENV-001 theo quy tắc dừng toàn cục. | NOT_TESTED | N/A | N/A |
| A-OH-CHOT | BD D, QT 05 | OH chốt bước 5 · A | KA | Sang bước 6, giữ mọi lượt trước | Chưa chạy; phiên E2E dừng tại M10 / ENV-001 theo quy tắc dừng toàn cục. | NOT_TESTED | N/A | N/A |
| A-DUCANH | QT §6, BM-10 | Quyết định đủ cảnh báo · A | TP | Lưu quyết định mới và giữ lịch sử cũ | Chưa chạy; phiên E2E dừng tại M10 / ENV-001 theo quy tắc dừng toàn cục. | NOT_TESTED | N/A | N/A |
| A-TUAN | QT §6, BM-10 | Rà soát phát sinh · A | TP | Có lần rà soát, đúng số phát sinh đang mở | Chưa chạy; phiên E2E dừng tại M10 / ENV-001 theo quy tắc dừng toàn cục. | NOT_TESTED | N/A | N/A |
| A-DONG | QT §6, BM-10 | Đóng phát sinh · A | KA | Có ngày xong và người xử lý, không mất lịch sử | Chưa chạy; phiên E2E dừng tại M10 / ENV-001 theo quy tắc dừng toàn cục. | NOT_TESTED | N/A | N/A |
| A-BC | BD D.4 | Báo cáo OH · A | KA | Lưu báo cáo cho đúng buổi OH, không tự kết thúc lắp đặt | Chưa chạy; phiên E2E dừng tại M10 / ENV-001 theo quy tắc dừng toàn cục. | NOT_TESTED | N/A | N/A |
| B-L1-DAT | BD D, QT 03 | L1 đặt lịch · B | KB | Một lịch mới đúng loại, lần trước vẫn tra được | Chưa chạy; phiên E2E dừng tại M10 / ENV-001 theo quy tắc dừng toàn cục. | NOT_TESTED | N/A | N/A |
| B-L1-MAP | BD D, QT 03 | L1 chỉ đường · B | KB | Đúng địa điểm đã chốt | Chưa chạy; phiên E2E dừng tại M10 / ENV-001 theo quy tắc dừng toàn cục. | NOT_TESTED | N/A | N/A |
| D05 | BD D.2 | Địa điểm sai | KB | Chuyển xét duyệt, không tự công nhận đúng vị trí | Chưa chạy; phiên E2E dừng tại M10 / ENV-001 theo quy tắc dừng toàn cục. | NOT_TESTED | N/A | N/A |
| D06 | BD D.2 | Xét ngoại lệ GPS | AD | Có lịch sử quyết định đúng thẩm quyền, không công nhận sai | Chưa chạy; phiên E2E dừng tại M10 / ENV-001 theo quy tắc dừng toàn cục. | NOT_TESTED | N/A | N/A |
| B-L1-GPS | BD D, QT 03 | L1 check-in · B | KB | Lượt cũ được giải quyết bằng quy trình chính thức. Nếu không có lối hợp lệ thì dừng | Chưa chạy; phiên E2E dừng tại M10 / ENV-001 theo quy tắc dừng toàn cục. | NOT_TESTED | N/A | N/A |
| B-L1-HT | BD D, QT 03 | L1 hiện trạng · B | KB | Một hiện trạng đúng lượt đã công nhận | Chưa chạy; phiên E2E dừng tại M10 / ENV-001 theo quy tắc dừng toàn cục. | NOT_TESTED | N/A | N/A |
| B-L1-DGL | BD D.2, UC-D07 | L1 đánh giá ngoài thang · B | CB | Không nhận mức ngoài 1–5 | Chưa chạy; phiên E2E dừng tại M10 / ENV-001 theo quy tắc dừng toàn cục. | NOT_TESTED | N/A | N/A |
| B-L1-DG | BD D.2, UC-D07 | L1 đánh giá · B | CB | Phản hồi của chủ nhà gắn đúng người và buổi | Chưa chạy; phiên E2E dừng tại M10 / ENV-001 theo quy tắc dừng toàn cục. | NOT_TESTED | N/A | N/A |
| B-L1-FORM | BD D, QT 03 | L1 lưu biểu mẫu · B | KB | Giữ bản nhập và bằng chứng đúng lượt. Nếu chỉ nhận bản đủ điều kiện, giữ nháp tới khi đủ giờ | Chưa chạy; phiên E2E dừng tại M10 / ENV-001 theo quy tắc dừng toàn cục. | NOT_TESTED | N/A | N/A |
| B-L1-BAO | BD D, QT 03 | L1 khuyến cáo · B | SB | Tin đúng nhóm, site, bước và lượt | Chưa chạy; phiên E2E dừng tại M10 / ENV-001 theo quy tắc dừng toàn cục. | NOT_TESTED | N/A | N/A |
| B-L1-MEO | BD D, QT 03 | L1 PIT méo · B | KB | Chặn khi thiếu kích thước hiệu chỉnh | Chưa chạy; phiên E2E dừng tại M10 / ENV-001 theo quy tắc dừng toàn cục. | NOT_TESTED | N/A | N/A |
| B-L1-SUA | BD D, QT 03 | L1 sửa PIT · B | KB | Có phiên bản sửa đúng số, giữ dấu vết cũ | Chưa chạy; phiên E2E dừng tại M10 / ENV-001 theo quy tắc dừng toàn cục. | NOT_TESTED | N/A | N/A |
| B-L1-PS | BD D, QT 03 | L1 mở phát sinh · B | KB | Mở đúng vấn đề đang theo dõi | Chưa chạy; phiên E2E dừng tại M10 / ENV-001 theo quy tắc dừng toàn cục. | NOT_TESTED | N/A | N/A |
| B-L1-XET | BD D, QT 03 | L1 thiếu lần cảnh báo · B | TP | Lưu căn cứ và lịch sử quyết định, chưa có cảnh báo các lượt sau | Chưa chạy; phiên E2E dừng tại M10 / ENV-001 theo quy tắc dừng toàn cục. | NOT_TESTED | N/A | N/A |
| B-L1-71 | BD D, QT 03 | L1 biên 71 giờ · B | KB | Bước 3 không đóng trước 72 giờ | Chưa chạy; phiên E2E dừng tại M10 / ENV-001 theo quy tắc dừng toàn cục. | NOT_TESTED | N/A | N/A |
| B-L1-CHOT | BD D, QT 03 | L1 chốt bước 3 · B | KB | Sang bước 4, giữ mọi lượt trước | Chưa chạy; phiên E2E dừng tại M10 / ENV-001 theo quy tắc dừng toàn cục. | NOT_TESTED | N/A | N/A |
| D03 | BD D.3 | Hủy lịch phụ | KB | Tạo yêu cầu cho lịch phụ, lịch chính không đổi | Chưa chạy; phiên E2E dừng tại M10 / ENV-001 theo quy tắc dừng toàn cục. | NOT_TESTED | N/A | N/A |
| D04 | BD D.3 | Duyệt hủy | AD | Lịch phụ không còn hiệu lực, không gửi nhắc cũ | Chưa chạy; phiên E2E dừng tại M10 / ENV-001 theo quy tắc dừng toàn cục. | NOT_TESTED | N/A | N/A |
| B-T2-DAT | BD D, QT 04 | T2 đặt lịch · B | KB | Một lịch mới đúng loại, lần trước vẫn tra được | Chưa chạy; phiên E2E dừng tại M10 / ENV-001 theo quy tắc dừng toàn cục. | NOT_TESTED | N/A | N/A |
| B-T2-MAP | BD D, QT 04 | T2 chỉ đường · B | KB | Đúng địa điểm đã chốt | Chưa chạy; phiên E2E dừng tại M10 / ENV-001 theo quy tắc dừng toàn cục. | NOT_TESTED | N/A | N/A |
| B-T2-GPS | BD D, QT 04 | T2 check-in · B | KB | Đúng lượt, GPS đạt điều kiện hoặc đi đường xét duyệt chính thức trước khi tiếp tục | Chưa chạy; phiên E2E dừng tại M10 / ENV-001 theo quy tắc dừng toàn cục. | NOT_TESTED | N/A | N/A |
| B-T2-HT | BD D, QT 04 | T2 hiện trạng · B | KB | Một hiện trạng đúng lượt đã công nhận | Chưa chạy; phiên E2E dừng tại M10 / ENV-001 theo quy tắc dừng toàn cục. | NOT_TESTED | N/A | N/A |
| B-T2-DG | BD D.2, UC-D07 | T2 đánh giá · B | CB | Phản hồi của chủ nhà gắn đúng người và buổi | Chưa chạy; phiên E2E dừng tại M10 / ENV-001 theo quy tắc dừng toàn cục. | NOT_TESTED | N/A | N/A |
| B-T2-FORM | BD D, QT 04 | T2 lưu biểu mẫu · B | KB | Phiên bản hiện hành lưu đủ checklist và số đo từng tầng | Chưa chạy; phiên E2E dừng tại M10 / ENV-001 theo quy tắc dừng toàn cục. | NOT_TESTED | N/A | N/A |
| B-T2-BAO | BD D, QT 04 | T2 khuyến cáo · B | SB | Tin đúng nhóm, site, bước và lượt | Chưa chạy; phiên E2E dừng tại M10 / ENV-001 theo quy tắc dừng toàn cục. | NOT_TESTED | N/A | N/A |
| B-T2-CHOT | BD D, QT 04 | T2 chốt bước 4 · B | KB | Sang bước 5, giữ mọi lượt trước | Chưa chạy; phiên E2E dừng tại M10 / ENV-001 theo quy tắc dừng toàn cục. | NOT_TESTED | N/A | N/A |
| B-OH-DAT | BD D, QT 05 | OH đặt lịch · B | KB | Một lịch mới đúng loại, lần trước vẫn tra được | Chưa chạy; phiên E2E dừng tại M10 / ENV-001 theo quy tắc dừng toàn cục. | NOT_TESTED | N/A | N/A |
| B-OH-MAP | BD D, QT 05 | OH chỉ đường · B | KB | Đúng địa điểm đã chốt | Chưa chạy; phiên E2E dừng tại M10 / ENV-001 theo quy tắc dừng toàn cục. | NOT_TESTED | N/A | N/A |
| B-OH-GPS | BD D, QT 05 | OH check-in · B | KB | Đúng lượt, GPS đạt điều kiện hoặc đi đường xét duyệt chính thức trước khi tiếp tục | Chưa chạy; phiên E2E dừng tại M10 / ENV-001 theo quy tắc dừng toàn cục. | NOT_TESTED | N/A | N/A |
| B-OH-HT | BD D, QT 05 | OH hiện trạng · B | KB | Một hiện trạng đúng lượt đã công nhận | Chưa chạy; phiên E2E dừng tại M10 / ENV-001 theo quy tắc dừng toàn cục. | NOT_TESTED | N/A | N/A |
| B-OH-DG | BD D.2, UC-D07 | OH đánh giá · B | CB | Phản hồi của chủ nhà gắn đúng người và buổi | Chưa chạy; phiên E2E dừng tại M10 / ENV-001 theo quy tắc dừng toàn cục. | NOT_TESTED | N/A | N/A |
| B-OH-FORM | BD D, QT 05 | OH lưu biểu mẫu · B | KB | Phiên bản hiện hành lưu đủ checklist và số đo từng tầng | Chưa chạy; phiên E2E dừng tại M10 / ENV-001 theo quy tắc dừng toàn cục. | NOT_TESTED | N/A | N/A |
| B-OH-BAO | BD D, QT 05 | OH khuyến cáo · B | SB | Tin đúng nhóm, site, bước và lượt | Chưa chạy; phiên E2E dừng tại M10 / ENV-001 theo quy tắc dừng toàn cục. | NOT_TESTED | N/A | N/A |
| B-OH-CHOT | BD D, QT 05 | OH chốt bước 5 · B | KB | Sang bước 6, giữ mọi lượt trước | Chưa chạy; phiên E2E dừng tại M10 / ENV-001 theo quy tắc dừng toàn cục. | NOT_TESTED | N/A | N/A |
| B-DUCANH | QT §6, BM-10 | Quyết định đủ cảnh báo · B | TP | Lưu quyết định mới và giữ lịch sử cũ | Chưa chạy; phiên E2E dừng tại M10 / ENV-001 theo quy tắc dừng toàn cục. | NOT_TESTED | N/A | N/A |
| B-TUAN | QT §6, BM-10 | Rà soát phát sinh · B | TP | Có lần rà soát, đúng số phát sinh đang mở | Chưa chạy; phiên E2E dừng tại M10 / ENV-001 theo quy tắc dừng toàn cục. | NOT_TESTED | N/A | N/A |
| B-DONG | QT §6, BM-10 | Đóng phát sinh · B | KB | Có ngày xong và người xử lý, không mất lịch sử | Chưa chạy; phiên E2E dừng tại M10 / ENV-001 theo quy tắc dừng toàn cục. | NOT_TESTED | N/A | N/A |
| B-BC | BD D.4 | Báo cáo OH · B | KB | Lưu báo cáo cho đúng buổi OH, không tự kết thúc lắp đặt | Chưa chạy; phiên E2E dừng tại M10 / ENV-001 theo quy tắc dừng toàn cục. | NOT_TESTED | N/A | N/A |

### Sản xuất và thi công

| Test ID | BD Reference | Chức năng | Vai trò | Kết quả mong đợi | Kết quả thực tế | Status | Issue ID | Evidence |
| --- | --- | --- | --- | --- | --- | --- | --- | --- |
| A-L4 | QT 06, BM-05 | Chốt thông số · A | KA | Bảng đủ tầng, dữ liệu hợp lệ, chờ duyệt | Chưa chạy; phiên E2E dừng tại M10 / ENV-001 theo quy tắc dừng toàn cục. | NOT_TESTED | N/A | N/A |
| A-LD | QT 06, BM-05 | Thiếu duyệt · A | KA | Không thể chốt sản xuất | Chưa chạy; phiên E2E dừng tại M10 / ENV-001 theo quy tắc dừng toàn cục. | NOT_TESTED | N/A | N/A |
| A-OK5 | QT 06, BM-05 | TP duyệt thông số · A | TP | Có phê duyệt đúng phiên bản | Chưa chạy; phiên E2E dừng tại M10 / ENV-001 theo quy tắc dừng toàn cục. | NOT_TESTED | N/A | N/A |
| A-CHOT5 | QT 06, BM-05 | Bảo vệ bản đã duyệt · A | KA | Không ghi đè âm thầm số đo đã duyệt | Chưa chạy; phiên E2E dừng tại M10 / ENV-001 theo quy tắc dừng toàn cục. | NOT_TESTED | N/A | N/A |
| A-P4Y | QT 6 | Đề nghị 40% · A | KT | Việc đúng đợt, đúng Sale, chưa đánh dấu gửi | Chưa chạy; phiên E2E dừng tại M10 / ENV-001 theo quy tắc dừng toàn cục. | NOT_TESTED | N/A | N/A |
| A-P4G | QT 6 | Ghi đã gửi 40% · A | SA | Có người, thời điểm, chứng từ, không phát thông điệp thật | Chưa chạy; phiên E2E dừng tại M10 / ENV-001 theo quy tắc dừng toàn cục. | NOT_TESTED | N/A | N/A |
| A-P4R | QT §4 | Ghi khoản 9999999 · A | SA | Đúng đợt, chờ xác nhận, lũy kế chưa đổi | Chưa chạy; phiên E2E dừng tại M10 / ENV-001 theo quy tắc dừng toàn cục. | NOT_TESTED | N/A | N/A |
| A-P4X | QT §4 | Đối soát 9999999 · A | KT | Chỉ tính khoản này một lần vào tổng theo PAY | Chưa chạy; phiên E2E dừng tại M10 / ENV-001 theo quy tắc dừng toàn cục. | NOT_TESTED | N/A | N/A |
| A-THIEU1 | QT 06 | Thiếu một đồng · A | KA | Chặn chốt trước đủ 40% | Chưa chạy; phiên E2E dừng tại M10 / ENV-001 theo quy tắc dừng toàn cục. | NOT_TESTED | N/A | N/A |
| A-P1R | QT §4 | Ghi khoản 1 · A | SA | Đúng đợt, chờ xác nhận, lũy kế chưa đổi | Chưa chạy; phiên E2E dừng tại M10 / ENV-001 theo quy tắc dừng toàn cục. | NOT_TESTED | N/A | N/A |
| A-P1X | QT §4 | Đối soát 1 · A | KT | Chỉ tính khoản này một lần vào tổng theo PAY | Chưa chạy; phiên E2E dừng tại M10 / ENV-001 theo quy tắc dừng toàn cục. | NOT_TESTED | N/A | N/A |
| A-DON | QT 06 | Giao gửi đơn · A | TP | Một công việc đúng site, chưa gửi | Chưa chạy; phiên E2E dừng tại M10 / ENV-001 theo quy tắc dừng toàn cục. | NOT_TESTED | N/A | N/A |
| A-DONGUI | QT 06 | Ghi nhận đơn · A | TP | Có dấu vết đơn và chứng cứ | Chưa chạy; phiên E2E dừng tại M10 / ENV-001 theo quy tắc dừng toàn cục. | NOT_TESTED | N/A | N/A |
| A-Q06 | QT 06 | Kết thúc bước 06 · A | KA | Sang bước 7 đúng một lần | Chưa chạy; phiên E2E dừng tại M10 / ENV-001 theo quy tắc dừng toàn cục. | NOT_TESTED | N/A | N/A |
| A-SX | §8.5 | Theo dõi sản xuất · A | TP | Biết tình trạng đặt sản xuất và công việc đang chờ, không tự ghi hàng về | Chưa chạy; phiên E2E dừng tại M10 / ENV-001 theo quy tắc dừng toàn cục. | NOT_TESTED | N/A | N/A |
| A-TG0 | BD E.1–3 | Số ngày không hợp lệ · A | KA | Không tạo kế hoạch | Chưa chạy; phiên E2E dừng tại M10 / ENV-001 theo quy tắc dừng toàn cục. | NOT_TESTED | N/A | N/A |
| A-TG | BD E.1–3 | Thỏa thuận lắp đặt · A | KA | Kế hoạch theo mẫu được gán, đúng ngày và số ngày | Chưa chạy; phiên E2E dừng tại M10 / ENV-001 theo quy tắc dừng toàn cục. | NOT_TESTED | N/A | N/A |
| A-MOC0 | BD E.1–3 | Chặn mốc thiếu mục · A | KA | Mốc chưa hoàn thành | Chưa chạy; phiên E2E dừng tại M10 / ENV-001 theo quy tắc dừng toàn cục. | NOT_TESTED | N/A | N/A |
| A-PLAN0 | BD E.1–3 | Chặn chốt toàn bộ sớm · A | KA | Kế hoạch vẫn mở | Chưa chạy; phiên E2E dừng tại M10 / ENV-001 theo quy tắc dừng toàn cục. | NOT_TESTED | N/A | N/A |
| A-LICHTC | BD E.1–3 | Lịch thi công · A | KA | Mốc ngày giữ đúng thỏa thuận, ghi nhận cảnh báo theo quy tắc có nguồn | Chưa chạy; phiên E2E dừng tại M10 / ENV-001 theo quy tắc dừng toàn cục. | NOT_TESTED | N/A | N/A |
| A-TRUOC | QT 07 | Chặn hàng đến sớm · A | KA | Chặn ghi nhận không hợp lệ | Chưa chạy; phiên E2E dừng tại M10 / ENV-001 theo quy tắc dừng toàn cục. | NOT_TESTED | N/A | N/A |
| A-RS | QT 07 | Rà soát trước hàng · A | KA | Đủ từng mục và chứng cứ riêng loại hàng | Chưa chạy; phiên E2E dừng tại M10 / ENV-001 theo quy tắc dừng toàn cục. | NOT_TESTED | N/A | N/A |
| A-P5Y | QT 9 | Đề nghị 50% · A | KT | Việc đúng đợt, đúng Sale, chưa đánh dấu gửi | Chưa chạy; phiên E2E dừng tại M10 / ENV-001 theo quy tắc dừng toàn cục. | NOT_TESTED | N/A | N/A |
| A-P5G | QT 9 | Ghi đã gửi 50% · A | SA | Có người, thời điểm, chứng từ, không phát thông điệp thật | Chưa chạy; phiên E2E dừng tại M10 / ENV-001 theo quy tắc dừng toàn cục. | NOT_TESTED | N/A | N/A |
| A-Q07 | QT 07 | Kết thúc bước 07 · A | KA | Sang 8, chưa có đợt thang | Chưa chạy; phiên E2E dừng tại M10 / ENV-001 theo quy tắc dừng toàn cục. | NOT_TESTED | N/A | N/A |
| A-KHUNG | QT 08, BM-06 | Nhận khung · A | KA | Một đợt khung riêng | Chưa chạy; phiên E2E dừng tại M10 / ENV-001 theo quy tắc dừng toàn cục. | NOT_TESTED | N/A | N/A |
| A-BOC | QT 08, BM-06 | Lắp khung · A | KA | Lưu phần đã làm, chưa buộc hoàn thiện của chủ nhà | Chưa chạy; phiên E2E dừng tại M10 / ENV-001 theo quy tắc dừng toàn cục. | NOT_TESTED | N/A | N/A |
| A-Q08 | QT 08 | Kết thúc bước 08 · A | KA | Sang bước 9 đúng một lần | Chưa chạy; phiên E2E dừng tại M10 / ENV-001 theo quy tắc dừng toàn cục. | NOT_TESTED | N/A | N/A |
| A-RS7 | QT 09 | Rà soát thang · A | KA | Ghi riêng lần kiểm thang sau lần khung | Chưa chạy; phiên E2E dừng tại M10 / ENV-001 theo quy tắc dừng toàn cục. | NOT_TESTED | N/A | N/A |
| A-HANG | QT 09 | Đợt thang về · A | KA | Đúng một đợt thang riêng sau khi đủ điều kiện | Chưa chạy; phiên E2E dừng tại M10 / ENV-001 theo quy tắc dừng toàn cục. | NOT_TESTED | N/A | N/A |
| A-P5R | QT §4 | Ghi khoản 50000000 · A | SA | Đúng đợt, chờ xác nhận, lũy kế chưa đổi | Chưa chạy; phiên E2E dừng tại M10 / ENV-001 theo quy tắc dừng toàn cục. | NOT_TESTED | N/A | N/A |
| A-P5X | QT §4 | Đối soát 50000000 · A | KT | Chỉ tính khoản này một lần vào tổng theo PAY | Chưa chạy; phiên E2E dừng tại M10 / ENV-001 theo quy tắc dừng toàn cục. | NOT_TESTED | N/A | N/A |
| A-CK0 | QT 09–11 | Thiếu cơ khí · A | KA | Dừng ở 9 dù đã đủ 90% | Chưa chạy; phiên E2E dừng tại M10 / ENV-001 theo quy tắc dừng toàn cục. | NOT_TESTED | N/A | N/A |
| A-CK | QT 09–11 | Cơ khí đến UD · A | KA | Đủ điều kiện đến mức UD, giữ phần TRƯỚC | Chưa chạy; phiên E2E dừng tại M10 / ENV-001 theo quy tắc dừng toàn cục. | NOT_TESTED | N/A | N/A |
| A-Q09 | QT 09 | Kết thúc bước 09 · A | KA | Sang bước 10 đúng một lần | Chưa chạy; phiên E2E dừng tại M10 / ENV-001 theo quy tắc dừng toàn cục. | NOT_TESTED | N/A | N/A |
| A-UD | QT 10 | Điện lần đầu · A | KA | Lưu trạng thái chạy tay, chưa tính tự động | Chưa chạy; phiên E2E dừng tại M10 / ENV-001 theo quy tắc dừng toàn cục. | NOT_TESTED | N/A | N/A |
| A-Q10 | QT 10 | Kết thúc bước 10 · A | KA | Sang bước 11 đúng một lần | Chưa chạy; phiên E2E dừng tại M10 / ENV-001 theo quy tắc dừng toàn cục. | NOT_TESTED | N/A | N/A |
| A-CK2 | QT 11 | Hoàn tất cơ khí · A | KA | Đủ chứng cứ nghiệm thu qua ảnh | Chưa chạy; phiên E2E dừng tại M10 / ENV-001 theo quy tắc dừng toàn cục. | NOT_TESTED | N/A | N/A |
| A-Q11 | QT 11 | Kết thúc bước 11 · A | KA | Sang bước 12 đúng một lần | Chưa chạy; phiên E2E dừng tại M10 / ENV-001 theo quy tắc dừng toàn cục. | NOT_TESTED | N/A | N/A |
| A-KINH0 | QT 12, BM-08 | Chặn kính về sớm · A | KA | Chặn nhận hàng | Chưa chạy; phiên E2E dừng tại M10 / ENV-001 theo quy tắc dừng toàn cục. | NOT_TESTED | N/A | N/A |
| A-MAT | QT 12, BM-08 | Hoàn thiện mặt tiền · A | KA | Có hai bản cập nhật trước khi kính về | Chưa chạy; phiên E2E dừng tại M10 / ENV-001 theo quy tắc dừng toàn cục. | NOT_TESTED | N/A | N/A |
| A-KINH | QT 12, BM-08 | Nhận kính · A | KA | Đủ ba đợt hàng tách biệt | Chưa chạy; phiên E2E dừng tại M10 / ENV-001 theo quy tắc dừng toàn cục. | NOT_TESTED | N/A | N/A |
| A-LOIK | QT 12, BM-08 | Lỗi kính · A | KA | Có người chịu trách nhiệm, ngày hẹn | Chưa chạy; phiên E2E dừng tại M10 / ENV-001 theo quy tắc dừng toàn cục. | NOT_TESTED | N/A | N/A |
| A-SUA8 | QT 12, BM-08 | Khắc phục kính · A | KA | Có lịch sử trước sau | Chưa chạy; phiên E2E dừng tại M10 / ENV-001 theo quy tắc dừng toàn cục. | NOT_TESTED | N/A | N/A |
| A-OP | QT 12, BM-08 | Nghiệm thu kính · A | KA | Đủ mục, Sale xác nhận hình thức, có căn cứ | Chưa chạy; phiên E2E dừng tại M10 / ENV-001 theo quy tắc dừng toàn cục. | NOT_TESTED | N/A | N/A |
| A-Q12 | QT 12 | Kết thúc bước 12 · A | KA | Sang bước 13 đúng một lần | Chưa chạy; phiên E2E dừng tại M10 / ENV-001 theo quy tắc dừng toàn cục. | NOT_TESTED | N/A | N/A |
| A-DIEN | QT 13 | Điện hoàn thiện · A | KA | Ba nhóm đạt, giữ kết quả chạy tay | Chưa chạy; phiên E2E dừng tại M10 / ENV-001 theo quy tắc dừng toàn cục. | NOT_TESTED | N/A | N/A |
| A-Q13 | QT 13 | Kết thúc bước 13 · A | KA | Sang bước 14 đúng một lần | Chưa chạy; phiên E2E dừng tại M10 / ENV-001 theo quy tắc dừng toàn cục. | NOT_TESTED | N/A | N/A |
| A-NK | BD E.2–3 | Nhật ký tiến độ · A | KA | Các lần ghi đúng thứ tự và người phụ trách | Chưa chạy; phiên E2E dừng tại M10 / ENV-001 theo quy tắc dừng toàn cục. | NOT_TESTED | N/A | N/A |
| A-MOC | BD E.2–3 | Chốt các mốc · A | KA | Số mục và mốc hoàn thành khớp mẫu | Chưa chạy; phiên E2E dừng tại M10 / ENV-001 theo quy tắc dừng toàn cục. | NOT_TESTED | N/A | N/A |
| A-LAP | BD E.2–3 | Chốt lắp đặt · A | KA | Ghi nhận hoàn thành, không tự đánh dấu đã kiểm định | Chưa chạy; phiên E2E dừng tại M10 / ENV-001 theo quy tắc dừng toàn cục. | NOT_TESTED | N/A | N/A |
| A-TIENDO | §8.5 | Tiến độ khách · A | CA | Đúng công trình và các mốc được chia sẻ, không lộ việc nội bộ | Chưa chạy; phiên E2E dừng tại M10 / ENV-001 theo quy tắc dừng toàn cục. | NOT_TESTED | N/A | N/A |
| B-L4 | QT 06, BM-05 | Chốt thông số · B | KB | Bảng đủ tầng, dữ liệu hợp lệ, chờ duyệt | Chưa chạy; phiên E2E dừng tại M10 / ENV-001 theo quy tắc dừng toàn cục. | NOT_TESTED | N/A | N/A |
| B-LD | QT 06, BM-05 | Thiếu duyệt · B | KB | Không thể chốt sản xuất | Chưa chạy; phiên E2E dừng tại M10 / ENV-001 theo quy tắc dừng toàn cục. | NOT_TESTED | N/A | N/A |
| B-OK5 | QT 06, BM-05 | TP duyệt thông số · B | TP | Có phê duyệt đúng phiên bản | Chưa chạy; phiên E2E dừng tại M10 / ENV-001 theo quy tắc dừng toàn cục. | NOT_TESTED | N/A | N/A |
| B-CHOT5 | QT 06, BM-05 | Bảo vệ bản đã duyệt · B | KB | Không ghi đè âm thầm số đo đã duyệt | Chưa chạy; phiên E2E dừng tại M10 / ENV-001 theo quy tắc dừng toàn cục. | NOT_TESTED | N/A | N/A |
| B-P4Y | QT 6 | Đề nghị 40% · B | KT | Việc đúng đợt, đúng Sale, chưa đánh dấu gửi | Chưa chạy; phiên E2E dừng tại M10 / ENV-001 theo quy tắc dừng toàn cục. | NOT_TESTED | N/A | N/A |
| B-P4G | QT 6 | Ghi đã gửi 40% · B | SB | Có người, thời điểm, chứng từ, không phát thông điệp thật | Chưa chạy; phiên E2E dừng tại M10 / ENV-001 theo quy tắc dừng toàn cục. | NOT_TESTED | N/A | N/A |
| B-P4R | QT §4 | Ghi khoản 9999999 · B | SB | Đúng đợt, chờ xác nhận, lũy kế chưa đổi | Chưa chạy; phiên E2E dừng tại M10 / ENV-001 theo quy tắc dừng toàn cục. | NOT_TESTED | N/A | N/A |
| B-P4X | QT §4 | Đối soát 9999999 · B | KT | Chỉ tính khoản này một lần vào tổng theo PAY | Chưa chạy; phiên E2E dừng tại M10 / ENV-001 theo quy tắc dừng toàn cục. | NOT_TESTED | N/A | N/A |
| B-THIEU1 | QT 06 | Thiếu một đồng · B | KB | Chặn chốt trước đủ 40% | Chưa chạy; phiên E2E dừng tại M10 / ENV-001 theo quy tắc dừng toàn cục. | NOT_TESTED | N/A | N/A |
| B-P1R | QT §4 | Ghi khoản 1 · B | SB | Đúng đợt, chờ xác nhận, lũy kế chưa đổi | Chưa chạy; phiên E2E dừng tại M10 / ENV-001 theo quy tắc dừng toàn cục. | NOT_TESTED | N/A | N/A |
| B-P1X | QT §4 | Đối soát 1 · B | KT | Chỉ tính khoản này một lần vào tổng theo PAY | Chưa chạy; phiên E2E dừng tại M10 / ENV-001 theo quy tắc dừng toàn cục. | NOT_TESTED | N/A | N/A |
| B-DON | QT 06 | Giao gửi đơn · B | TP | Một công việc đúng site, chưa gửi | Chưa chạy; phiên E2E dừng tại M10 / ENV-001 theo quy tắc dừng toàn cục. | NOT_TESTED | N/A | N/A |
| B-DONGUI | QT 06 | Ghi nhận đơn · B | TP | Có dấu vết đơn và chứng cứ | Chưa chạy; phiên E2E dừng tại M10 / ENV-001 theo quy tắc dừng toàn cục. | NOT_TESTED | N/A | N/A |
| B-Q06 | QT 06 | Kết thúc bước 06 · B | KB | Sang bước 7 đúng một lần | Chưa chạy; phiên E2E dừng tại M10 / ENV-001 theo quy tắc dừng toàn cục. | NOT_TESTED | N/A | N/A |
| B-SX | §8.5 | Theo dõi sản xuất · B | TP | Biết tình trạng đặt sản xuất và công việc đang chờ, không tự ghi hàng về | Chưa chạy; phiên E2E dừng tại M10 / ENV-001 theo quy tắc dừng toàn cục. | NOT_TESTED | N/A | N/A |
| B-TG0 | BD E.1–3 | Số ngày không hợp lệ · B | KB | Không tạo kế hoạch | Chưa chạy; phiên E2E dừng tại M10 / ENV-001 theo quy tắc dừng toàn cục. | NOT_TESTED | N/A | N/A |
| B-TG | BD E.1–3 | Thỏa thuận lắp đặt · B | KB | Kế hoạch theo mẫu được gán, đúng ngày và số ngày | Chưa chạy; phiên E2E dừng tại M10 / ENV-001 theo quy tắc dừng toàn cục. | NOT_TESTED | N/A | N/A |
| B-MOC0 | BD E.1–3 | Chặn mốc thiếu mục · B | KB | Mốc chưa hoàn thành | Chưa chạy; phiên E2E dừng tại M10 / ENV-001 theo quy tắc dừng toàn cục. | NOT_TESTED | N/A | N/A |
| B-PLAN0 | BD E.1–3 | Chặn chốt toàn bộ sớm · B | KB | Kế hoạch vẫn mở | Chưa chạy; phiên E2E dừng tại M10 / ENV-001 theo quy tắc dừng toàn cục. | NOT_TESTED | N/A | N/A |
| B-LICHTC | BD E.1–3 | Lịch thi công · B | KB | Mốc ngày giữ đúng thỏa thuận, ghi nhận cảnh báo theo quy tắc có nguồn | Chưa chạy; phiên E2E dừng tại M10 / ENV-001 theo quy tắc dừng toàn cục. | NOT_TESTED | N/A | N/A |
| B-TRUOC | QT 07 | Chặn hàng đến sớm · B | KB | Chặn ghi nhận không hợp lệ | Chưa chạy; phiên E2E dừng tại M10 / ENV-001 theo quy tắc dừng toàn cục. | NOT_TESTED | N/A | N/A |
| B-RS | QT 07 | Rà soát trước hàng · B | KB | Đủ từng mục và chứng cứ riêng loại hàng | Chưa chạy; phiên E2E dừng tại M10 / ENV-001 theo quy tắc dừng toàn cục. | NOT_TESTED | N/A | N/A |
| B-P5Y | QT 9 | Đề nghị 50% · B | KT | Việc đúng đợt, đúng Sale, chưa đánh dấu gửi | Chưa chạy; phiên E2E dừng tại M10 / ENV-001 theo quy tắc dừng toàn cục. | NOT_TESTED | N/A | N/A |
| B-P5G | QT 9 | Ghi đã gửi 50% · B | SB | Có người, thời điểm, chứng từ, không phát thông điệp thật | Chưa chạy; phiên E2E dừng tại M10 / ENV-001 theo quy tắc dừng toàn cục. | NOT_TESTED | N/A | N/A |
| B-Q07 | QT 07 | Kết thúc bước 07 · B | KB | Sang 9, bước 8 SKIPPED theo loại thang | Chưa chạy; phiên E2E dừng tại M10 / ENV-001 theo quy tắc dừng toàn cục. | NOT_TESTED | N/A | N/A |
| B-BOQUA | QT 08 | Bỏ lắp khung · B | KB | Không yêu cầu hoặc cho ghi lắp khung trên hố gạch | Chưa chạy; phiên E2E dừng tại M10 / ENV-001 theo quy tắc dừng toàn cục. | NOT_TESTED | N/A | N/A |
| B-HANG | QT 09 | Đợt thang về · B | KB | Đúng một đợt thang riêng sau khi đủ điều kiện | Chưa chạy; phiên E2E dừng tại M10 / ENV-001 theo quy tắc dừng toàn cục. | NOT_TESTED | N/A | N/A |
| B-P5R | QT §4 | Ghi khoản 50000000 · B | SB | Đúng đợt, chờ xác nhận, lũy kế chưa đổi | Chưa chạy; phiên E2E dừng tại M10 / ENV-001 theo quy tắc dừng toàn cục. | NOT_TESTED | N/A | N/A |
| B-P5X | QT §4 | Đối soát 50000000 · B | KT | Chỉ tính khoản này một lần vào tổng theo PAY | Chưa chạy; phiên E2E dừng tại M10 / ENV-001 theo quy tắc dừng toàn cục. | NOT_TESTED | N/A | N/A |
| B-CK0 | QT 09–11 | Thiếu cơ khí · B | KB | Dừng ở 9 dù đã đủ 90% | Chưa chạy; phiên E2E dừng tại M10 / ENV-001 theo quy tắc dừng toàn cục. | NOT_TESTED | N/A | N/A |
| B-CK | QT 09–11 | Cơ khí đến UD · B | KB | Đủ điều kiện đến mức UD, giữ phần TRƯỚC | Chưa chạy; phiên E2E dừng tại M10 / ENV-001 theo quy tắc dừng toàn cục. | NOT_TESTED | N/A | N/A |
| B-Q09 | QT 09 | Kết thúc bước 09 · B | KB | Sang bước 10 đúng một lần | Chưa chạy; phiên E2E dừng tại M10 / ENV-001 theo quy tắc dừng toàn cục. | NOT_TESTED | N/A | N/A |
| B-UD | QT 10 | Điện lần đầu · B | KB | Lưu trạng thái chạy tay, chưa tính tự động | Chưa chạy; phiên E2E dừng tại M10 / ENV-001 theo quy tắc dừng toàn cục. | NOT_TESTED | N/A | N/A |
| B-Q10 | QT 10 | Kết thúc bước 10 · B | KB | Sang bước 11 đúng một lần | Chưa chạy; phiên E2E dừng tại M10 / ENV-001 theo quy tắc dừng toàn cục. | NOT_TESTED | N/A | N/A |
| B-CK2 | QT 11 | Hoàn tất cơ khí · B | KB | Đủ chứng cứ nghiệm thu qua ảnh | Chưa chạy; phiên E2E dừng tại M10 / ENV-001 theo quy tắc dừng toàn cục. | NOT_TESTED | N/A | N/A |
| B-Q11 | QT 11 | Kết thúc bước 11 · B | KB | Sang bước 12 đúng một lần | Chưa chạy; phiên E2E dừng tại M10 / ENV-001 theo quy tắc dừng toàn cục. | NOT_TESTED | N/A | N/A |
| B-SILL | QT 12, BM-07 | Gạch thiếu dán sill · B | KB | Chặn ở 12 | Chưa chạy; phiên E2E dừng tại M10 / ENV-001 theo quy tắc dừng toàn cục. | NOT_TESTED | N/A | N/A |
| B-OP | QT 12, BM-07 | Nhánh ốp đá · B | KB | Đá không bắt dán sill, không cần BM-08 và hàng kính | Chưa chạy; phiên E2E dừng tại M10 / ENV-001 theo quy tắc dừng toàn cục. | NOT_TESTED | N/A | N/A |
| B-Q12 | QT 12 | Kết thúc bước 12 · B | KB | Sang bước 13 đúng một lần | Chưa chạy; phiên E2E dừng tại M10 / ENV-001 theo quy tắc dừng toàn cục. | NOT_TESTED | N/A | N/A |
| B-DIEN | QT 13 | Điện hoàn thiện · B | KB | Ba nhóm đạt, giữ kết quả chạy tay | Chưa chạy; phiên E2E dừng tại M10 / ENV-001 theo quy tắc dừng toàn cục. | NOT_TESTED | N/A | N/A |
| B-Q13 | QT 13 | Kết thúc bước 13 · B | KB | Sang bước 14 đúng một lần | Chưa chạy; phiên E2E dừng tại M10 / ENV-001 theo quy tắc dừng toàn cục. | NOT_TESTED | N/A | N/A |
| B-NK | BD E.2–3 | Nhật ký tiến độ · B | KB | Các lần ghi đúng thứ tự và người phụ trách | Chưa chạy; phiên E2E dừng tại M10 / ENV-001 theo quy tắc dừng toàn cục. | NOT_TESTED | N/A | N/A |
| B-MOC | BD E.2–3 | Chốt các mốc · B | KB | Số mục và mốc hoàn thành khớp mẫu | Chưa chạy; phiên E2E dừng tại M10 / ENV-001 theo quy tắc dừng toàn cục. | NOT_TESTED | N/A | N/A |
| B-LAP | BD E.2–3 | Chốt lắp đặt · B | KB | Ghi nhận hoàn thành, không tự đánh dấu đã kiểm định | Chưa chạy; phiên E2E dừng tại M10 / ENV-001 theo quy tắc dừng toàn cục. | NOT_TESTED | N/A | N/A |
| B-TIENDO | §8.5 | Tiến độ khách · B | CB | Đúng công trình và các mốc được chia sẻ, không lộ việc nội bộ | Chưa chạy; phiên E2E dừng tại M10 / ENV-001 theo quy tắc dừng toàn cục. | NOT_TESTED | N/A | N/A |

### Kiểm định và bàn giao

| Test ID | BD Reference | Chức năng | Vai trò | Kết quả mong đợi | Kết quả thực tế | Status | Issue ID | Evidence |
| --- | --- | --- | --- | --- | --- | --- | --- | --- |
| A-KDINH | QT 14, BM-09 | Hẹn kiểm định · A | TP | Có ngày và căn cứ đã báo các bên | Chưa chạy; phiên E2E dừng tại M10 / ENV-001 theo quy tắc dừng toàn cục. | NOT_TESTED | N/A | N/A |
| A-TRUOT | QT 14, BM-09 | Kiểm định không đạt · A | KA | Chặn bàn giao, chưa thu cuối, có phát sinh | Chưa chạy; phiên E2E dừng tại M10 / ENV-001 theo quy tắc dừng toàn cục. | NOT_TESTED | N/A | N/A |
| A-LAI | QT 14, BM-09 | Sửa và kiểm định lại · A | KA | Giữ dấu vết lần không đạt, có chứng cứ lần sau | Chưa chạy; phiên E2E dừng tại M10 / ENV-001 theo quy tắc dừng toàn cục. | NOT_TESTED | N/A | N/A |
| A-DAT | QT 14, BM-09 | Kiểm định đạt · A | KA | Thể hiện kết quả đạt, chưa tự bàn giao | Chưa chạy; phiên E2E dừng tại M10 / ENV-001 theo quy tắc dừng toàn cục. | NOT_TESTED | N/A | N/A |
| A-QUYEN | QT 14, BM-09 | Giới hạn của Sale · A | SA | Không sửa được phần kỹ thuật qua UI | Chưa chạy; phiên E2E dừng tại M10 / ENV-001 theo quy tắc dừng toàn cục. | NOT_TESTED | N/A | N/A |
| A-BAN | QT 14, BM-09 | Bàn giao cho khách · A | SA | Bằng chứng bàn giao đúng công trình, phần kỹ thuật còn nguyên | Chưa chạy; phiên E2E dừng tại M10 / ENV-001 theo quy tắc dừng toàn cục. | NOT_TESTED | N/A | N/A |
| A-Y10 | QT 14, BM-09 | Đề nghị thu cuối · A | KT | Việc thu cuối đúng người | Chưa chạy; phiên E2E dừng tại M10 / ENV-001 theo quy tắc dừng toàn cục. | NOT_TESTED | N/A | N/A |
| A-G10 | QT 14, BM-09 | Nhận đề nghị · A | SA | Có bằng chứng riêng cho đợt cuối | Chưa chạy; phiên E2E dừng tại M10 / ENV-001 theo quy tắc dừng toàn cục. | NOT_TESTED | N/A | N/A |
| A-NO10 | QT 14, BM-09 | Chặn thiếu 10% · A | SA | Không chuyển bảo trì | Chưa chạy; phiên E2E dừng tại M10 / ENV-001 theo quy tắc dừng toàn cục. | NOT_TESTED | N/A | N/A |
| A-R10 | QT 14, BM-09 | Ghi thu cuối · A | SA | Chờ đối soát, không tự tăng tổng xác nhận | Chưa chạy; phiên E2E dừng tại M10 / ENV-001 theo quy tắc dừng toàn cục. | NOT_TESTED | N/A | N/A |
| A-X10 | QT 14, BM-09 | Xác nhận thu cuối · A | KT | Tổng xác nhận 100 triệu, còn 0 | Chưa chạy; phiên E2E dừng tại M10 / ENV-001 theo quy tắc dừng toàn cục. | NOT_TESTED | N/A | N/A |
| A-Q14 | QT 14, BM-09 | Hoàn thành bàn giao · A | KA → SA | Sang bước 15 khi đủ hồ sơ, giữ kết quả kiểm định | Chưa chạy; phiên E2E dừng tại M10 / ENV-001 theo quy tắc dừng toàn cục. | NOT_TESTED | N/A | N/A |
| A-KH14 | QT 14, §8.5 | Khách xem bàn giao · A | CA | Đúng trạng thái đã bàn giao, chỉ hiện tài liệu được chia sẻ | Chưa chạy; phiên E2E dừng tại M10 / ENV-001 theo quy tắc dừng toàn cục. | NOT_TESTED | N/A | N/A |
| A-CHUA15 | QT 15 | Chặn trước tiếp nhận · A | VT | Vẫn ở 15 | Chưa chạy; phiên E2E dừng tại M10 / ENV-001 theo quy tắc dừng toàn cục. | NOT_TESTED | N/A | N/A |
| A-NHAN15 | QT 15 | Tiếp nhận bảo trì · A | BT | Đúng thời điểm và người nhận | Chưa chạy; phiên E2E dừng tại M10 / ENV-001 theo quy tắc dừng toàn cục. | NOT_TESTED | N/A | N/A |
| A-Q15 | QT 15 | Chuyển bảo trì · A | VT | Sang bước 16, giữ biên nhận và lịch sử công trình | Chưa chạy; phiên E2E dừng tại M10 / ENV-001 theo quy tắc dừng toàn cục. | NOT_TESTED | N/A | N/A |
| B-KDINH | QT 14, BM-09 | Hẹn kiểm định · B | TP | Có ngày và căn cứ đã báo các bên | Chưa chạy; phiên E2E dừng tại M10 / ENV-001 theo quy tắc dừng toàn cục. | NOT_TESTED | N/A | N/A |
| B-TRUOT | QT 14, BM-09 | Kiểm định không đạt · B | KB | Chặn bàn giao, chưa thu cuối, có phát sinh | Chưa chạy; phiên E2E dừng tại M10 / ENV-001 theo quy tắc dừng toàn cục. | NOT_TESTED | N/A | N/A |
| B-LAI | QT 14, BM-09 | Sửa và kiểm định lại · B | KB | Giữ dấu vết lần không đạt, có chứng cứ lần sau | Chưa chạy; phiên E2E dừng tại M10 / ENV-001 theo quy tắc dừng toàn cục. | NOT_TESTED | N/A | N/A |
| B-DAT | QT 14, BM-09 | Kiểm định đạt · B | KB | Thể hiện kết quả đạt, chưa tự bàn giao | Chưa chạy; phiên E2E dừng tại M10 / ENV-001 theo quy tắc dừng toàn cục. | NOT_TESTED | N/A | N/A |
| B-QUYEN | QT 14, BM-09 | Giới hạn của Sale · B | SB | Không sửa được phần kỹ thuật qua UI | Chưa chạy; phiên E2E dừng tại M10 / ENV-001 theo quy tắc dừng toàn cục. | NOT_TESTED | N/A | N/A |
| B-BAN | QT 14, BM-09 | Bàn giao cho khách · B | SB | Bằng chứng bàn giao đúng công trình, phần kỹ thuật còn nguyên | Chưa chạy; phiên E2E dừng tại M10 / ENV-001 theo quy tắc dừng toàn cục. | NOT_TESTED | N/A | N/A |
| B-Y10 | QT 14, BM-09 | Đề nghị thu cuối · B | KT | Việc thu cuối đúng người | Chưa chạy; phiên E2E dừng tại M10 / ENV-001 theo quy tắc dừng toàn cục. | NOT_TESTED | N/A | N/A |
| B-G10 | QT 14, BM-09 | Nhận đề nghị · B | SB | Có bằng chứng riêng cho đợt cuối | Chưa chạy; phiên E2E dừng tại M10 / ENV-001 theo quy tắc dừng toàn cục. | NOT_TESTED | N/A | N/A |
| B-NO10 | QT 14, BM-09 | Chặn thiếu 10% · B | SB | Không chuyển bảo trì | Chưa chạy; phiên E2E dừng tại M10 / ENV-001 theo quy tắc dừng toàn cục. | NOT_TESTED | N/A | N/A |
| B-R10 | QT 14, BM-09 | Ghi thu cuối · B | SB | Chờ đối soát, không tự tăng tổng xác nhận | Chưa chạy; phiên E2E dừng tại M10 / ENV-001 theo quy tắc dừng toàn cục. | NOT_TESTED | N/A | N/A |
| B-X10 | QT 14, BM-09 | Xác nhận thu cuối · B | KT | Tổng xác nhận 100 triệu, còn 0 | Chưa chạy; phiên E2E dừng tại M10 / ENV-001 theo quy tắc dừng toàn cục. | NOT_TESTED | N/A | N/A |
| B-Q14 | QT 14, BM-09 | Hoàn thành bàn giao · B | KB → SB | Sang bước 15 khi đủ hồ sơ, giữ kết quả kiểm định | Chưa chạy; phiên E2E dừng tại M10 / ENV-001 theo quy tắc dừng toàn cục. | NOT_TESTED | N/A | N/A |
| B-KH14 | QT 14, §8.5 | Khách xem bàn giao · B | CB | Đúng trạng thái đã bàn giao, chỉ hiện tài liệu được chia sẻ | Chưa chạy; phiên E2E dừng tại M10 / ENV-001 theo quy tắc dừng toàn cục. | NOT_TESTED | N/A | N/A |
| B-CHUA15 | QT 15 | Chặn trước tiếp nhận · B | VT | Vẫn ở 15 | Chưa chạy; phiên E2E dừng tại M10 / ENV-001 theo quy tắc dừng toàn cục. | NOT_TESTED | N/A | N/A |
| B-NHAN15 | QT 15 | Tiếp nhận bảo trì · B | BT | Đúng thời điểm và người nhận | Chưa chạy; phiên E2E dừng tại M10 / ENV-001 theo quy tắc dừng toàn cục. | NOT_TESTED | N/A | N/A |
| B-Q15 | QT 15 | Chuyển bảo trì · B | VT | Sang bước 16, giữ biên nhận và lịch sử công trình | Chưa chạy; phiên E2E dừng tại M10 / ENV-001 theo quy tắc dừng toàn cục. | NOT_TESTED | N/A | N/A |

### Bảo trì và bảo dưỡng

| Test ID | BD Reference | Chức năng | Vai trò | Kết quả mong đợi | Kết quả thực tế | Status | Issue ID | Evidence |
| --- | --- | --- | --- | --- | --- | --- | --- | --- |
| A-MAU | QT 16, BM-11 | Mẫu bảo trì · A | BT | Phiên bản mới đúng loại, chưa dùng khi chưa duyệt | Chưa chạy; phiên E2E dừng tại M10 / ENV-001 theo quy tắc dừng toàn cục. | NOT_TESTED | N/A | N/A |
| A-DUYET11 | QT 16, BM-11 | Duyệt mẫu · A | TP | Chỉ dùng mẫu ACTIVE đúng loại | Chưa chạy; phiên E2E dừng tại M10 / ENV-001 theo quy tắc dừng toàn cục. | NOT_TESTED | N/A | N/A |
| A-PLAN | QT 16, BM-11 | Phân công bảo trì · A | AD | Có kế hoạch, đúng người đủ chức trách | Chưa chạy; phiên E2E dừng tại M10 / ENV-001 theo quy tắc dừng toàn cục. | NOT_TESTED | N/A | N/A |
| A-CHUKY | QT 16, BM-11 | Ngày đầu tiên · A | BT | Một kỳ đầu sau 2 tháng lịch từ ngày lập, đúng quy tắc cuối tháng | Chưa chạy; phiên E2E dừng tại M10 / ENV-001 theo quy tắc dừng toàn cục. | NOT_TESTED | N/A | N/A |
| A-KH15 | QT 16, BM-11 | Lịch của chủ nhà · A | CA | Chỉ thấy kỳ của đúng dự án | Chưa chạy; phiên E2E dừng tại M10 / ENV-001 theo quy tắc dừng toàn cục. | NOT_TESTED | N/A | N/A |
| A-SOM16 | QT 16, BM-11 | Ngăn hoàn tất sớm · A | BT | Không có phiếu hoàn tất trước hạn | Chưa chạy; phiên E2E dừng tại M10 / ENV-001 theo quy tắc dừng toàn cục. | NOT_TESTED | N/A | N/A |
| A-GPS16 | QT 16, BM-11 | Check-in bảo trì · A | BT | APPROVED đúng công trình | Chưa chạy; phiên E2E dừng tại M10 / ENV-001 theo quy tắc dừng toàn cục. | NOT_TESTED | N/A | N/A |
| A-CHECK | QT 16, BM-11 | Checklist bảo trì · A | BT | Không hoàn thành khi thiếu, danh sách khớp đúng thứ tự mẫu | Chưa chạy; phiên E2E dừng tại M10 / ENV-001 theo quy tắc dừng toàn cục. | NOT_TESTED | N/A | N/A |
| A-ANH16 | QT 16, BM-11 | Năm nhóm ảnh · A | BT | Thiếu ảnh không chốt được, đủ năm nhóm đúng hình | Chưa chạy; phiên E2E dừng tại M10 / ENV-001 theo quy tắc dừng toàn cục. | NOT_TESTED | N/A | N/A |
| A-KY16 | QT 16, BM-11 | Ký phiếu · A | BT | Không đóng phiếu thiếu chữ ký, đúng vai trò ở hai ô | Chưa chạy; phiên E2E dừng tại M10 / ENV-001 theo quy tắc dừng toàn cục. | NOT_TESTED | N/A | N/A |
| A-HEN16 | QT 16, BM-11 | Ngày kỳ tiếp · A | BT | Chặn ngày không hợp lệ, ngày mặc định cộng hai tháng lịch | Chưa chạy; phiên E2E dừng tại M10 / ENV-001 theo quy tắc dừng toàn cục. | NOT_TESTED | N/A | N/A |
| A-Q16 | QT 16, BM-11 | Hoàn tất kỳ đầu · A | BT | Có phiếu COMPLETED, bước 16 ghi hoàn tất, không tạo trùng | Chưa chạy; phiên E2E dừng tại M10 / ENV-001 theo quy tắc dừng toàn cục. | NOT_TESTED | N/A | N/A |
| A-KE | QT 16, BM-11 | Sinh kỳ tiếp · A | BT | Một ID mới SCHEDULED tính từ ngày thực hiện thực tế | Chưa chạy; phiên E2E dừng tại M10 / ENV-001 theo quy tắc dừng toàn cục. | NOT_TESTED | N/A | N/A |
| A-LS16 | QT 16, BM-11 | Lịch sử khách · A | CA | Một kết quả đã làm và một lịch tương lai, đúng dự án | Chưa chạy; phiên E2E dừng tại M10 / ENV-001 theo quy tắc dừng toàn cục. | NOT_TESTED | N/A | N/A |
| A-AD16 | QT 16, BM-11 | Theo dõi bảo trì · A | AD | Phản ánh người làm, kỳ đã xong và lịch mới theo quyền | Chưa chạy; phiên E2E dừng tại M10 / ENV-001 theo quy tắc dừng toàn cục. | NOT_TESTED | N/A | N/A |
| B-MAU | QT 16, BM-11 | Mẫu bảo trì · B | BT | Phiên bản mới đúng loại, chưa dùng khi chưa duyệt | Chưa chạy; phiên E2E dừng tại M10 / ENV-001 theo quy tắc dừng toàn cục. | NOT_TESTED | N/A | N/A |
| B-DUYET11 | QT 16, BM-11 | Duyệt mẫu · B | TP | Chỉ dùng mẫu ACTIVE đúng loại | Chưa chạy; phiên E2E dừng tại M10 / ENV-001 theo quy tắc dừng toàn cục. | NOT_TESTED | N/A | N/A |
| B-PLAN | QT 16, BM-11 | Phân công bảo trì · B | AD | Có kế hoạch, đúng người đủ chức trách | Chưa chạy; phiên E2E dừng tại M10 / ENV-001 theo quy tắc dừng toàn cục. | NOT_TESTED | N/A | N/A |
| B-CHUKY | QT 16, BM-11 | Ngày đầu tiên · B | BT | Một kỳ đầu sau 2 tháng lịch từ ngày lập, đúng quy tắc cuối tháng | Chưa chạy; phiên E2E dừng tại M10 / ENV-001 theo quy tắc dừng toàn cục. | NOT_TESTED | N/A | N/A |
| B-KH15 | QT 16, BM-11 | Lịch của chủ nhà · B | CB | Chỉ thấy kỳ của đúng dự án | Chưa chạy; phiên E2E dừng tại M10 / ENV-001 theo quy tắc dừng toàn cục. | NOT_TESTED | N/A | N/A |
| B-SOM16 | QT 16, BM-11 | Ngăn hoàn tất sớm · B | BT | Không có phiếu hoàn tất trước hạn | Chưa chạy; phiên E2E dừng tại M10 / ENV-001 theo quy tắc dừng toàn cục. | NOT_TESTED | N/A | N/A |
| B-DOI0 | QT 16 | Đổi thiếu lý do · B | BT | Từ chối đổi | Chưa chạy; phiên E2E dừng tại M10 / ENV-001 theo quy tắc dừng toàn cục. | NOT_TESTED | N/A | N/A |
| B-DOIHEN | QT 16 | Đổi lịch có lý do · B | BT | Có lịch sử đổi, ngày mới có hiệu lực | Chưa chạy; phiên E2E dừng tại M10 / ENV-001 theo quy tắc dừng toàn cục. | NOT_TESTED | N/A | N/A |
| B-TRE | §8.6 | Kỳ quá hạn · B | BT | BT thấy quá hạn, chưa tự đóng phiếu | Chưa chạy; phiên E2E dừng tại M10 / ENV-001 theo quy tắc dừng toàn cục. | NOT_TESTED | N/A | N/A |
| B-GPS16 | QT 16, BM-11 | Check-in bảo trì · B | BT | PENDING chờ Admin, chưa hoàn tất được | Chưa chạy; phiên E2E dừng tại M10 / ENV-001 theo quy tắc dừng toàn cục. | NOT_TESTED | N/A | N/A |
| B-GPSDUYET | QT 16 | Duyệt check-in ngoại lệ · B | AD | BT đọc lại APPROVED | Chưa chạy; phiên E2E dừng tại M10 / ENV-001 theo quy tắc dừng toàn cục. | NOT_TESTED | N/A | N/A |
| B-CHECK | QT 16, BM-11 | Checklist bảo trì · B | BT | Không hoàn thành khi thiếu, danh sách khớp đúng thứ tự mẫu | Chưa chạy; phiên E2E dừng tại M10 / ENV-001 theo quy tắc dừng toàn cục. | NOT_TESTED | N/A | N/A |
| B-ANH16 | QT 16, BM-11 | Năm nhóm ảnh · B | BT | Thiếu ảnh không chốt được, đủ năm nhóm đúng hình | Chưa chạy; phiên E2E dừng tại M10 / ENV-001 theo quy tắc dừng toàn cục. | NOT_TESTED | N/A | N/A |
| B-KY16 | QT 16, BM-11 | Ký phiếu · B | BT | Không đóng phiếu thiếu chữ ký, đúng vai trò ở hai ô | Chưa chạy; phiên E2E dừng tại M10 / ENV-001 theo quy tắc dừng toàn cục. | NOT_TESTED | N/A | N/A |
| B-HEN16 | QT 16, BM-11 | Ngày kỳ tiếp · B | BT | Chặn ngày không hợp lệ, ngày mặc định cộng hai tháng lịch | Chưa chạy; phiên E2E dừng tại M10 / ENV-001 theo quy tắc dừng toàn cục. | NOT_TESTED | N/A | N/A |
| B-Q16 | QT 16, BM-11 | Hoàn tất kỳ đầu · B | BT | Có phiếu COMPLETED, bước 16 ghi hoàn tất, không tạo trùng | Chưa chạy; phiên E2E dừng tại M10 / ENV-001 theo quy tắc dừng toàn cục. | NOT_TESTED | N/A | N/A |
| B-KE | QT 16, BM-11 | Sinh kỳ tiếp · B | BT | Một ID mới SCHEDULED tính từ ngày thực hiện thực tế | Chưa chạy; phiên E2E dừng tại M10 / ENV-001 theo quy tắc dừng toàn cục. | NOT_TESTED | N/A | N/A |
| B-LS16 | QT 16, BM-11 | Lịch sử khách · B | CB | Một kết quả đã làm và một lịch tương lai, đúng dự án | Chưa chạy; phiên E2E dừng tại M10 / ENV-001 theo quy tắc dừng toàn cục. | NOT_TESTED | N/A | N/A |
| B-AD16 | QT 16, BM-11 | Theo dõi bảo trì · B | AD | Phản ánh người làm, kỳ đã xong và lịch mới theo quyền | Chưa chạy; phiên E2E dừng tại M10 / ENV-001 theo quy tắc dừng toàn cục. | NOT_TESTED | N/A | N/A |
| A-VONG | QT 16, BM-11 | Bắt đầu kỳ tiếp theo · A | BT | Kỳ mới thao tác độc lập, không dùng nhầm ảnh hoặc chữ ký kỳ đầu | Chưa chạy; phiên E2E dừng tại M10 / ENV-001 theo quy tắc dừng toàn cục. | NOT_TESTED | N/A | N/A |
| B-VONG | QT 16, BM-11 | Bắt đầu kỳ tiếp theo · B | BT | Kỳ mới thao tác độc lập, không dùng nhầm ảnh hoặc chữ ký kỳ đầu | Chưa chạy; phiên E2E dừng tại M10 / ENV-001 theo quy tắc dừng toàn cục. | NOT_TESTED | N/A | N/A |

### AI và tự động hóa

| Test ID | BD Reference | Chức năng | Vai trò | Kết quả mong đợi | Kết quả thực tế | Status | Issue ID | Evidence |
| --- | --- | --- | --- | --- | --- | --- | --- | --- |
| G01 | BD B.2–4 | Đầu vào phân tích | SA | Tác vụ xuất phát từ nội dung thật của Sale A | Chưa chạy; phiên E2E dừng tại M10 / ENV-001 theo quy tắc dừng toàn cục. | BLOCKED | ENV-001 | ~/.local/state/metalift/qa/QA-20261228-232823/fix/qa-regression.md |
| G02 | BD B.4 | Kết quả worker | SA | Có kết quả thuộc chính tin nhắn vừa gửi | Chưa chạy; phiên E2E dừng tại M10 / ENV-001 theo quy tắc dừng toàn cục. | BLOCKED | ENV-001 | ~/.local/state/metalift/qa/QA-20261228-232823/fix/qa-regression.md |
| G03 | BD B.1,4 | Điểm và bằng chứng | SA | Có căn cứ đúng nội dung Sale, không gán lời khách cho Sale | Chưa chạy; phiên E2E dừng tại M10 / ENV-001 theo quy tắc dừng toàn cục. | BLOCKED | ENV-001 | ~/.local/state/metalift/qa/QA-20261228-232823/fix/qa-regression.md |
| G04 | BD B.2 | Nhận diện tiềm năng | SA | Có phân loại dựa vào cuộc trò chuyện | Chưa chạy; phiên E2E dừng tại M10 / ENV-001 theo quy tắc dừng toàn cục. | BLOCKED | ENV-001 | ~/.local/state/metalift/qa/QA-20261228-232823/fix/qa-regression.md |
| G05 | BD B.3 | Cảm xúc | SA | Nội dung phù hợp bằng chứng, không bịa cảm xúc | Chưa chạy; phiên E2E dừng tại M10 / ENV-001 theo quy tắc dừng toàn cục. | BLOCKED | ENV-001 | ~/.local/state/metalift/qa/QA-20261228-232823/fix/qa-regression.md |
| G06 | BD B.3 | Đề xuất hành động | SA | Hướng dẫn liên quan nhu cầu, không tự thực hiện cam kết | Chưa chạy; phiên E2E dừng tại M10 / ENV-001 theo quy tắc dừng toàn cục. | BLOCKED | ENV-001 | ~/.local/state/metalift/qa/QA-20261228-232823/fix/qa-regression.md |
| G08 | BD G | Tình huống cần rà soát | SB | Đánh giá phản ánh bằng chứng ít, nếu dưới 80 phát hiện mới theo source | Chưa chạy; phiên E2E dừng tại M10 / ENV-001 theo quy tắc dừng toàn cục. | BLOCKED | ENV-001 | ~/.local/state/metalift/qa/QA-20261228-232823/fix/qa-regression.md |
| G09 | BD G | Cảnh báo Admin | AD | Có yêu cầu gắn đúng Sale B, đúng nội dung | Chưa chạy; phiên E2E dừng tại M10 / ENV-001 theo quy tắc dừng toàn cục. | BLOCKED | ENV-001 | ~/.local/state/metalift/qa/QA-20261228-232823/fix/qa-regression.md |
| G10 | BD G | Chờ chỉ thị | AD | Yêu cầu còn chờ, không tự phát chỉ thị | Chưa chạy; phiên E2E dừng tại M10 / ENV-001 theo quy tắc dừng toàn cục. | BLOCKED | ENV-001 | ~/.local/state/metalift/qa/QA-20261228-232823/fix/qa-regression.md |
| G11 | BD G | Chỉ thị trống | AD | Báo lỗi, chưa phát chỉ thị | Chưa chạy; phiên E2E dừng tại M10 / ENV-001 theo quy tắc dừng toàn cục. | BLOCKED | ENV-001 | ~/.local/state/metalift/qa/QA-20261228-232823/fix/qa-regression.md |
| G12 | BD G | Gửi chỉ thị | AD | Một chỉ thị liên kết đúng yêu cầu, có dấu vết | Chưa chạy; phiên E2E dừng tại M10 / ENV-001 theo quy tắc dừng toàn cục. | BLOCKED | ENV-001 | ~/.local/state/metalift/qa/QA-20261228-232823/fix/qa-regression.md |
| G14 | BD G | Ngăn xử lý lặp | AD | Không có lần thi hành ngoài ý muốn | Chưa chạy; phiên E2E dừng tại M10 / ENV-001 theo quy tắc dừng toàn cục. | BLOCKED | ENV-001 | ~/.local/state/metalift/qa/QA-20261228-232823/fix/qa-regression.md |
| G15 | BD G | Rà soát liên tục | AD | Nhận diện thay đổi theo nghiệp vụ được duyệt, phân biệt tác vụ hội thoại với rà soát chủ động | NOT_VERIFIED | NOT_TESTED | N/A | N/A |
| G16 | §8.8 | AI không khả dụng | SB | Lưu được hội thoại, có trạng thái chờ hoặc lỗi rõ ràng, không giả kết quả | Chưa chạy; phiên E2E dừng tại M10 / ENV-001 theo quy tắc dừng toàn cục. | NOT_TESTED | N/A | N/A |
| G17 | §8.8 | Phục hồi AI | SB | Xử lý được tin mới, lịch sử cũ không biến mất | Chưa chạy; phiên E2E dừng tại M10 / ENV-001 theo quy tắc dừng toàn cục. | NOT_TESTED | N/A | N/A |

### Thông báo

| Test ID | BD Reference | Chức năng | Vai trò | Kết quả mong đợi | Kết quả thực tế | Status | Issue ID | Evidence |
| --- | --- | --- | --- | --- | --- | --- | --- | --- |
| N01 | REQ-X02 | Cấp quyền thông báo | KA | Từ chối không gây crash, cho phép dẫn tới đăng ký thiết bị nếu hỗ trợ | NOT_VERIFIED | NOT_TESTED | N/A | N/A |
| A-THONGBAO | §8.1 | Thông báo phân công · A | SA | Đúng Lead và người nhận, mở S08 | Chưa chạy; phiên E2E dừng tại M10 / ENV-001 theo quy tắc dừng toàn cục. | NOT_TESTED | N/A | N/A |
| A-NHAC | BD B.3 | Nhắc chăm sóc · A | SA | Một FOLLOW_UP đúng thời điểm được hỗ trợ, đúng Lead | Chưa chạy; phiên E2E dừng tại M10 / ENV-001 theo quy tắc dừng toàn cục. | NOT_TESTED | N/A | N/A |
| B-THONGBAO | §8.1 | Thông báo phân công · B | SB | Đúng Lead và người nhận, mở S08 | Chưa chạy; phiên E2E dừng tại M10 / ENV-001 theo quy tắc dừng toàn cục. | NOT_TESTED | N/A | N/A |
| B-NHAC | BD B.3 | Nhắc chăm sóc · B | SB | Một FOLLOW_UP đúng thời điểm được hỗ trợ, đúng Lead | Chưa chạy; phiên E2E dừng tại M10 / ENV-001 theo quy tắc dừng toàn cục. | NOT_TESTED | N/A | N/A |
| G07 | BD B.3 | Nhận hướng dẫn | SA | Đúng Sale, tư vấn gắn đúng hội thoại | Chưa chạy; phiên E2E dừng tại M10 / ENV-001 theo quy tắc dừng toàn cục. | BLOCKED | ENV-001 | ~/.local/state/metalift/qa/QA-20261228-232823/fix/qa-regression.md |
| G13 | BD G | Thực hiện chỉ thị | SB | Đúng một hướng dẫn từ AD gửi Sale B | Chưa chạy; phiên E2E dừng tại M10 / ENV-001 theo quy tắc dừng toàn cục. | BLOCKED | ENV-001 | ~/.local/state/metalift/qa/QA-20261228-232823/fix/qa-regression.md |
| X25 | §8.3 | Thông báo về hợp đồng | SA | Nhận thông tin đúng hợp đồng và trạng thái, không mở hồ sơ B | Chưa chạy; phiên E2E dừng tại M10 / ENV-001 theo quy tắc dừng toàn cục. | NOT_TESTED | N/A | N/A |
| N07 | REQ-X02 | Đã đọc | AD | Đúng mục đã đọc, bộ đếm thay đổi tương ứng | Chưa chạy; phiên E2E dừng tại M10 / ENV-001 theo quy tắc dừng toàn cục. | NOT_TESTED | N/A | N/A |
| A-TBKT | BD C.2 | Thông báo kỹ thuật · A | KA | Đi đúng dự án và không gửi sang KT khác | Chưa chạy; phiên E2E dừng tại M10 / ENV-001 theo quy tắc dừng toàn cục. | NOT_TESTED | N/A | N/A |
| B-TBKT | BD C.2 | Thông báo kỹ thuật · B | KB | Đi đúng dự án và không gửi sang KT khác | Chưa chạy; phiên E2E dừng tại M10 / ENV-001 theo quy tắc dừng toàn cục. | NOT_TESTED | N/A | N/A |
| A-THS | BD C.4 | Lịch phía Sale · A | SA | Sale nhận lịch khớp ngày và chủ nhà | Chưa chạy; phiên E2E dừng tại M10 / ENV-001 theo quy tắc dừng toàn cục. | NOT_TESTED | N/A | N/A |
| A-THC | BD C.4 | Lịch phía khách · A | CA | Chủ nhà nhận lịch đúng dự án | Chưa chạy; phiên E2E dừng tại M10 / ENV-001 theo quy tắc dừng toàn cục. | NOT_TESTED | N/A | N/A |
| B-THS | BD C.4 | Lịch phía Sale · B | SB | Sale nhận lịch khớp ngày và chủ nhà | Chưa chạy; phiên E2E dừng tại M10 / ENV-001 theo quy tắc dừng toàn cục. | NOT_TESTED | N/A | N/A |
| B-THC | BD C.4 | Lịch phía khách · B | CB | Chủ nhà nhận lịch đúng dự án | Chưa chạy; phiên E2E dừng tại M10 / ENV-001 theo quy tắc dừng toàn cục. | NOT_TESTED | N/A | N/A |
| N02 | REQ-X02 | Push nền | KA | Hiện đúng một mục, mở đúng lịch | Chưa chạy; phiên E2E dừng tại M10 / ENV-001 theo quy tắc dừng toàn cục. | NOT_TESTED | N/A | N/A |
| A-L1-N3 | BD D, QT 03 | L1 nhắc T−3 · A | KA | Không sớm, đúng một nhắc trong ngày cho lịch này, mở đúng chi tiết | Chưa chạy; phiên E2E dừng tại M10 / ENV-001 theo quy tắc dừng toàn cục. | NOT_TESTED | N/A | N/A |
| N03 | REQ-X02 | Push màn hình khóa | KA | Không rò nội dung nhạy cảm, mở lịch đúng phiên | Chưa chạy; phiên E2E dừng tại M10 / ENV-001 theo quy tắc dừng toàn cục. | NOT_TESTED | N/A | N/A |
| A-L1-N2 | BD D, QT 03 | L1 nhắc T−2 · A | KA | Không sớm, đúng một nhắc trong ngày cho lịch này, mở đúng chi tiết | Chưa chạy; phiên E2E dừng tại M10 / ENV-001 theo quy tắc dừng toàn cục. | NOT_TESTED | N/A | N/A |
| N04 | REQ-X02 | Push tiền cảnh | KA | Nhận tin đúng phiên, ghi trạng thái hiển thị thực tế theo OS | Chưa chạy; phiên E2E dừng tại M10 / ENV-001 theo quy tắc dừng toàn cục. | NOT_TESTED | N/A | N/A |
| A-L1-N1 | BD D, QT 03 | L1 nhắc T−1 · A | KA | Không sớm, đúng một nhắc trong ngày cho lịch này, mở đúng chi tiết | Chưa chạy; phiên E2E dừng tại M10 / ENV-001 theo quy tắc dừng toàn cục. | NOT_TESTED | N/A | N/A |
| N06 | REQ-X01 | Chuyển người cùng role | KB | Không lộ hồ sơ KA và không nhận mới thay KA | Chưa chạy; phiên E2E dừng tại M10 / ENV-001 theo quy tắc dừng toàn cục. | NOT_TESTED | N/A | N/A |
| A-T3-N3 | BD D, QT 04 | T3 nhắc T−3 · A | KA | Không sớm, đúng một nhắc trong ngày cho lịch này, mở đúng chi tiết | Chưa chạy; phiên E2E dừng tại M10 / ENV-001 theo quy tắc dừng toàn cục. | NOT_TESTED | N/A | N/A |
| A-T3-N2 | BD D, QT 04 | T3 nhắc T−2 · A | KA | Không sớm, đúng một nhắc trong ngày cho lịch này, mở đúng chi tiết | Chưa chạy; phiên E2E dừng tại M10 / ENV-001 theo quy tắc dừng toàn cục. | NOT_TESTED | N/A | N/A |
| A-T3-N1 | BD D, QT 04 | T3 nhắc T−1 · A | KA | Không sớm, đúng một nhắc trong ngày cho lịch này, mở đúng chi tiết | Chưa chạy; phiên E2E dừng tại M10 / ENV-001 theo quy tắc dừng toàn cục. | NOT_TESTED | N/A | N/A |
| A-T5-N3 | BD D, QT 04 | T5 nhắc T−3 · A | KA | Không sớm, đúng một nhắc trong ngày cho lịch này, mở đúng chi tiết | Chưa chạy; phiên E2E dừng tại M10 / ENV-001 theo quy tắc dừng toàn cục. | NOT_TESTED | N/A | N/A |
| A-T5-N2 | BD D, QT 04 | T5 nhắc T−2 · A | KA | Không sớm, đúng một nhắc trong ngày cho lịch này, mở đúng chi tiết | Chưa chạy; phiên E2E dừng tại M10 / ENV-001 theo quy tắc dừng toàn cục. | NOT_TESTED | N/A | N/A |
| A-T5-N1 | BD D, QT 04 | T5 nhắc T−1 · A | KA | Không sớm, đúng một nhắc trong ngày cho lịch này, mở đúng chi tiết | Chưa chạy; phiên E2E dừng tại M10 / ENV-001 theo quy tắc dừng toàn cục. | NOT_TESTED | N/A | N/A |
| A-OH-N3 | BD D, QT 05 | OH nhắc T−3 · A | KA | Không sớm, đúng một nhắc trong ngày cho lịch này, mở đúng chi tiết | Chưa chạy; phiên E2E dừng tại M10 / ENV-001 theo quy tắc dừng toàn cục. | NOT_TESTED | N/A | N/A |
| A-OH-N2 | BD D, QT 05 | OH nhắc T−2 · A | KA | Không sớm, đúng một nhắc trong ngày cho lịch này, mở đúng chi tiết | Chưa chạy; phiên E2E dừng tại M10 / ENV-001 theo quy tắc dừng toàn cục. | NOT_TESTED | N/A | N/A |
| A-OH-N1 | BD D, QT 05 | OH nhắc T−1 · A | KA | Không sớm, đúng một nhắc trong ngày cho lịch này, mở đúng chi tiết | Chưa chạy; phiên E2E dừng tại M10 / ENV-001 theo quy tắc dừng toàn cục. | NOT_TESTED | N/A | N/A |
| N05 | REQ-X02 | Khởi động từ push | KB | Khôi phục phiên hợp lệ hoặc yêu cầu đăng nhập, đích đúng lịch | Chưa chạy; phiên E2E dừng tại M10 / ENV-001 theo quy tắc dừng toàn cục. | NOT_TESTED | N/A | N/A |
| B-L1-N3 | BD D, QT 03 | L1 nhắc T−3 · B | KB | Không sớm, đúng một nhắc trong ngày cho lịch này, mở đúng chi tiết | Chưa chạy; phiên E2E dừng tại M10 / ENV-001 theo quy tắc dừng toàn cục. | NOT_TESTED | N/A | N/A |
| N08 | REQ-X02 | Thử lại giao tin | KB | Phân biệt SENT, PENDING, FAILED với nhận thật, không nhân đôi | Chưa chạy; phiên E2E dừng tại M10 / ENV-001 theo quy tắc dừng toàn cục. | NOT_TESTED | N/A | N/A |
| B-L1-N2 | BD D, QT 03 | L1 nhắc T−2 · B | KB | Không sớm, đúng một nhắc trong ngày cho lịch này, mở đúng chi tiết | Chưa chạy; phiên E2E dừng tại M10 / ENV-001 theo quy tắc dừng toàn cục. | NOT_TESTED | N/A | N/A |
| B-L1-N1 | BD D, QT 03 | L1 nhắc T−1 · B | KB | Không sớm, đúng một nhắc trong ngày cho lịch này, mở đúng chi tiết | Chưa chạy; phiên E2E dừng tại M10 / ENV-001 theo quy tắc dừng toàn cục. | NOT_TESTED | N/A | N/A |
| B-T2-N3 | BD D, QT 04 | T2 nhắc T−3 · B | KB | Không sớm, đúng một nhắc trong ngày cho lịch này, mở đúng chi tiết | Chưa chạy; phiên E2E dừng tại M10 / ENV-001 theo quy tắc dừng toàn cục. | NOT_TESTED | N/A | N/A |
| B-T2-N2 | BD D, QT 04 | T2 nhắc T−2 · B | KB | Không sớm, đúng một nhắc trong ngày cho lịch này, mở đúng chi tiết | Chưa chạy; phiên E2E dừng tại M10 / ENV-001 theo quy tắc dừng toàn cục. | NOT_TESTED | N/A | N/A |
| B-T2-N1 | BD D, QT 04 | T2 nhắc T−1 · B | KB | Không sớm, đúng một nhắc trong ngày cho lịch này, mở đúng chi tiết | Chưa chạy; phiên E2E dừng tại M10 / ENV-001 theo quy tắc dừng toàn cục. | NOT_TESTED | N/A | N/A |
| B-OH-N3 | BD D, QT 05 | OH nhắc T−3 · B | KB | Không sớm, đúng một nhắc trong ngày cho lịch này, mở đúng chi tiết | Chưa chạy; phiên E2E dừng tại M10 / ENV-001 theo quy tắc dừng toàn cục. | NOT_TESTED | N/A | N/A |
| B-OH-N2 | BD D, QT 05 | OH nhắc T−2 · B | KB | Không sớm, đúng một nhắc trong ngày cho lịch này, mở đúng chi tiết | Chưa chạy; phiên E2E dừng tại M10 / ENV-001 theo quy tắc dừng toàn cục. | NOT_TESTED | N/A | N/A |
| B-OH-N1 | BD D, QT 05 | OH nhắc T−1 · B | KB | Không sớm, đúng một nhắc trong ngày cho lịch này, mở đúng chi tiết | Chưa chạy; phiên E2E dừng tại M10 / ENV-001 theo quy tắc dừng toàn cục. | NOT_TESTED | N/A | N/A |
| X23 | BD F | Nhắc bảo hành | BT | Đúng dịch vụ, người nhận và cửa sổ nhắc. Không suy bảo hành từ bảo trì | Chưa chạy; phiên E2E dừng tại M10 / ENV-001 theo quy tắc dừng toàn cục. | NOT_TESTED | N/A | N/A |
| A-BT3 | BD F, QT 16 | Nhắc bảo trì T−3 · A | BT | Đúng một thông báo cho BT, đúng ngày và mở đúng lịch | Chưa chạy; phiên E2E dừng tại M10 / ENV-001 theo quy tắc dừng toàn cục. | NOT_TESTED | N/A | N/A |
| A-BT2 | BD F, QT 16 | Nhắc bảo trì T−2 · A | BT | Đúng một thông báo cho BT, đúng ngày và mở đúng lịch | Chưa chạy; phiên E2E dừng tại M10 / ENV-001 theo quy tắc dừng toàn cục. | NOT_TESTED | N/A | N/A |
| A-BT1 | BD F, QT 16 | Nhắc bảo trì T−1 · A | BT | Đúng một thông báo cho BT, đúng ngày và mở đúng lịch | Chưa chạy; phiên E2E dừng tại M10 / ENV-001 theo quy tắc dừng toàn cục. | NOT_TESTED | N/A | N/A |
| A-BT0 | BD F, QT 16 | Nhắc bảo trì T−0 · A | BT | Đúng một thông báo cho BT, đúng ngày và mở đúng lịch | Chưa chạy; phiên E2E dừng tại M10 / ENV-001 theo quy tắc dừng toàn cục. | NOT_TESTED | N/A | N/A |
| B-BT3 | BD F, QT 16 | Nhắc bảo trì T−3 · B | BT | Đúng một thông báo cho BT, đúng ngày và mở đúng lịch | Chưa chạy; phiên E2E dừng tại M10 / ENV-001 theo quy tắc dừng toàn cục. | NOT_TESTED | N/A | N/A |
| B-BT2 | BD F, QT 16 | Nhắc bảo trì T−2 · B | BT | Đúng một thông báo cho BT, đúng ngày và mở đúng lịch | Chưa chạy; phiên E2E dừng tại M10 / ENV-001 theo quy tắc dừng toàn cục. | NOT_TESTED | N/A | N/A |
| B-BT1 | BD F, QT 16 | Nhắc bảo trì T−1 · B | BT | Đúng một thông báo cho BT, đúng ngày và mở đúng lịch | Chưa chạy; phiên E2E dừng tại M10 / ENV-001 theo quy tắc dừng toàn cục. | NOT_TESTED | N/A | N/A |
| B-BT0 | BD F, QT 16 | Nhắc bảo trì T−0 · B | BT | Đúng một thông báo cho BT, đúng ngày và mở đúng lịch | Chưa chạy; phiên E2E dừng tại M10 / ENV-001 theo quy tắc dừng toàn cục. | NOT_TESTED | N/A | N/A |
| B-TREH | §8.6 | Admin biết quá hạn · B | AD | Một cảnh báo đúng lịch trong ngày | Chưa chạy; phiên E2E dừng tại M10 / ENV-001 theo quy tắc dừng toàn cục. | NOT_TESTED | N/A | N/A |

### Kiểm thử xuyên suốt

| Test ID | BD Reference | Chức năng | Vai trò | Kết quả mong đợi | Kết quả thực tế | Status | Issue ID | Evidence |
| --- | --- | --- | --- | --- | --- | --- | --- | --- |
| X13 | §8.9 | Mạng chậm và lỗi | AD | Có loading, lỗi và retry rõ, không kẹt hoặc nhảy dữ liệu | NOT_VERIFIED | NOT_TESTED | N/A | N/A |
| X14 | §8.9 | Giao diện 4 vai trò | AD | Mọi màn cuộn được, nút chính không bị che, lỗi và mục chưa hỗ trợ có giải thích | NOT_VERIFIED | NOT_TESTED | N/A | N/A |
| X19 | §8.9 | Danh mục chức năng | AD | Nêu rõ chức năng chưa hỗ trợ nếu có, không phát lệnh thay cấu hình | NOT_VERIFIED | NOT_TESTED | N/A | N/A |
| X22 | §8.9 | Màn hình hồ sơ | AD | Kết quả đúng chức danh, thay bộ lọc không còn dữ liệu cũ | NOT_VERIFIED | NOT_TESTED | N/A | N/A |
| X01 | §8.9 | Phiên hết hạn | SA | Ứng dụng duy trì đúng người dùng và không lặp request vô hạn | NOT_VERIFIED | NOT_TESTED | N/A | N/A |
| X02 | §8.9 | Trạng thái rỗng | SA | Thấy trạng thái trống và có thể tìm lại | NOT_VERIFIED | NOT_TESTED | N/A | N/A |
| X03 | §8.9 | Nhận tin khi đang mở | SA | Tin cập nhật không cần thao tác, chỉ một lần | Chưa chạy; phiên E2E dừng tại M10 / ENV-001 theo quy tắc dừng toàn cục. | NOT_TESTED | N/A | N/A |
| X04 | §8.9 | Giao thức WebSocket | Ops | Có bằng chứng socket thực nếu hỗ trợ. GET lặp chỉ chứng minh polling | Chưa chạy; phiên E2E dừng tại M10 / ENV-001 theo quy tắc dừng toàn cục. | NOT_TESTED | N/A | N/A |
| X05 | §8.9 | Mất mạng khi gửi | SB | Hiện lỗi có thể phục hồi, một tin duy nhất | Chưa chạy; phiên E2E dừng tại M10 / ENV-001 theo quy tắc dừng toàn cục. | NOT_TESTED | N/A | N/A |
| X18 | §8.9 | Hiệu suất | SA | Đúng chỉ số được trả về hoặc trạng thái thiếu dữ liệu có căn cứ | Chưa chạy; phiên E2E dừng tại M10 / ENV-001 theo quy tắc dừng toàn cục. | BLOCKED | ENV-001 | ~/.local/state/metalift/qa/QA-20261228-232823/fix/qa-regression.md |
| X11 | §8.9 | Đọc lại tệp | SA | Đúng ảnh QA và có quyền xem, lỗi phải rõ nếu không hỗ trợ | Chưa chạy; phiên E2E dừng tại M10 / ENV-001 theo quy tắc dừng toàn cục. | NOT_TESTED | N/A | N/A |
| X20 | BD C.1 | Xem hợp đồng của khách | CA | Đúng chủ nhà và trạng thái, không lộ hồ sơ B | Chưa chạy; phiên E2E dừng tại M10 / ENV-001 theo quy tắc dừng toàn cục. | NOT_TESTED | N/A | N/A |
| X12 | §8.9 | Cách ly ảnh | SB | Không lộ ảnh, hồ sơ hoặc tệp cache của A | Chưa chạy; phiên E2E dừng tại M10 / ENV-001 theo quy tắc dừng toàn cục. | NOT_TESTED | N/A | N/A |
| X09 | §8.9 | Từ chối quyền ảnh | KA | Có thông báo an toàn, trở lại form không mất dữ liệu | Chưa chạy; phiên E2E dừng tại M10 / ENV-001 theo quy tắc dừng toàn cục. | NOT_TESTED | N/A | N/A |
| X10 | §8.9 | Upload gián đoạn | KA | Hiện lỗi, tải lại không nhân đôi chứng cứ | Chưa chạy; phiên E2E dừng tại M10 / ENV-001 theo quy tắc dừng toàn cục. | NOT_TESTED | N/A | N/A |
| X21 | BD D.2 | Khe dưới ngưỡng | KA | Không tự áp quy tắc từ 50 mm | Chưa chạy; phiên E2E dừng tại M10 / ENV-001 theo quy tắc dừng toàn cục. | NOT_TESTED | N/A | N/A |
| X15 | §8.9 | Điều kiện phát hành | Ops | Có bằng chứng riêng từng điều kiện bắt buộc trên bản đích | Chưa chạy; phiên E2E dừng tại M10 / ENV-001 theo quy tắc dừng toàn cục. | NOT_TESTED | N/A | N/A |
| X16 | §14 | Hoàn nguyên | Ops | Không có cấu hình tạm ảnh hưởng người dùng hay việc gửi ra ngoài | NOT_VERIFIED | NOT_TESTED | N/A | N/A |
## 4. Quy trình kỹ thuật

Mã ca mốc giúp tìm nhanh, chỉ chốt bước khi các tiêu chí liên quan đều đủ bằng chứng. Với B-08, đánh giá hành vi bỏ qua bước khung.

| Step ID | Bước kỹ thuật | Loại công trình | Biểu mẫu | Điều kiện bắt đầu | Điều kiện hoàn thành | Kết quả thực tế | Status | Issue ID | Ca mốc |
| --- | --- | --- | --- | --- | --- | --- | --- | --- | --- |
| A-01 | Tiếp nhận và phân công | GLASS 6 | BM-01 | Đã ký, cọc 30 triệu xác nhận | TP giao KT, Sale bàn giao, đủ khảo sát cải tạo nếu áp dụng | Chưa chạy; phiên E2E dừng tại M10 / ENV-001 trước khi mở UI. | NOT_TESTED | N/A | N/A |
| A-02 | Hướng dẫn PIT | GLASS 6 | BM-01 | KT phụ trách, bản vẽ hoặc hồ sơ cải tạo | Ghi hướng dẫn, chứng cứ và xác nhận đã hiểu | Chưa chạy; phiên E2E dừng tại M10 / ENV-001 trước khi mở UI. | NOT_TESTED | N/A | N/A |
| A-03 | L1, kiểm tra PIT | GLASS 6 | BM-02 | Có lịch, bê tông đủ 72 giờ để chốt | Đủ A–D/H, chéo, địa chỉ, ảnh và cảnh báo, hố méo đã xử lý | Chưa chạy; phiên E2E dừng tại M10 / ENV-001 trước khi mở UI. | NOT_TESTED | N/A | N/A |
| A-04 | L2 và lượt giữa | GLASS 6 | BM-03 | Đến tầng theo nhánh | Đủ mọi tầng và cảnh báo của từng lượt T3 và T5 | Chưa chạy; phiên E2E dừng tại M10 / ENV-001 trước khi mở UI. | NOT_TESTED | N/A | N/A |
| A-05 | L3, OH | GLASS 6 | BM-04 | Đến tầng trên cùng | Chốt OH, đường điện 3P, đo dọc hố và báo cáo | Chưa chạy; phiên E2E dừng tại M10 / ENV-001 trước khi mở UI. | NOT_TESTED | N/A | N/A |
| A-06 | L4, đặt sản xuất | GLASS 6 | BM-05 | Xong tum, tiếp cận được PIT–tum | TP duyệt, đủ 40% gồm cọc, có đề nghị và đơn | Chưa chạy; phiên E2E dừng tại M10 / ENV-001 trước khi mở UI. | NOT_TESTED | N/A | N/A |
| A-07 | Rà soát trước hàng | GLASS 6 | BM-06 và BM-07 | Có dự kiến ngày về | Đủ phần TRƯỚC tương ứng, tách khung với thang | Chưa chạy; phiên E2E dừng tại M10 / ENV-001 trước khi mở UI. | NOT_TESTED | N/A | N/A |
| A-08 | Lắp khung | GLASS 6 | BM-06 | Khung về sau rà soát | Bọc khung, kiểm khe, nhắc đá mặt tiền | Chưa chạy; phiên E2E dừng tại M10 / ENV-001 trước khi mở UI. | NOT_TESTED | N/A | N/A |
| A-09 | Cơ khí | GLASS 6 | BM-07 | Thang đã về, đủ 3P | Đủ 90%, cơ khí tới UD | Chưa chạy; phiên E2E dừng tại M10 / ENV-001 trước khi mở UI. | NOT_TESTED | N/A | N/A |
| A-10 | Điện lần đầu | GLASS 6 | BM-09.1 | Cơ khí sẵn sàng | Chạy tay, báo lại cơ khí | Chưa chạy; phiên E2E dừng tại M10 / ENV-001 trước khi mở UI. | NOT_TESTED | N/A | N/A |
| A-11 | Hoàn thiện cơ khí | GLASS 6 | BM-07 | UD đạt | Hoàn tất, kiểm inox và ảnh | Chưa chạy; phiên E2E dừng tại M10 / ENV-001 trước khi mở UI. | NOT_TESTED | N/A | N/A |
| A-12 | Ốp và kính | GLASS 6 | BM-06/07/08/10 | Hoàn tất cơ khí | Kính về đúng thứ tự, đạt checklist, xử lý vấn đề | Chưa chạy; phiên E2E dừng tại M10 / ENV-001 trước khi mở UI. | NOT_TESTED | N/A | N/A |
| A-13 | Hoàn thiện điện | GLASS 6 | BM-09.2 | Mặt ngoài hoàn thành | Chạy tự động, cửa và thiết bị an toàn đủ | Chưa chạy; phiên E2E dừng tại M10 / ENV-001 trước khi mở UI. | NOT_TESTED | N/A | N/A |
| A-14 | Kiểm định và bàn giao | GLASS 6 | BM-09.3–4 | Điện xong, có lịch | Kiểm định đạt sau thử lại, Sale bàn giao, thu đủ 100% | Chưa chạy; phiên E2E dừng tại M10 / ENV-001 trước khi mở UI. | NOT_TESTED | N/A | N/A |
| A-15 | Chuyển bảo trì | GLASS 6 | Hồ sơ tiếp nhận | Đã kiểm định và thu đủ | Bảo trì nhận, Vật tư đóng bước | Chưa chạy; phiên E2E dừng tại M10 / ENV-001 trước khi mở UI. | NOT_TESTED | N/A | N/A |
| A-16 | Thực hiện dịch vụ | GLASS 6 | BM-11, BM-10 | Mẫu được duyệt, đã đến hạn, check-in hợp lệ | Phiếu hoàn tất, hai chữ ký, năm nhóm ảnh, sinh lịch tiếp | Chưa chạy; phiên E2E dừng tại M10 / ENV-001 trước khi mở UI. | NOT_TESTED | N/A | N/A |
| B-01 | Tiếp nhận và phân công | MASONRY 4 | BM-01 | Đã ký, cọc 30 triệu xác nhận | TP giao KT, Sale bàn giao, đủ khảo sát cải tạo nếu áp dụng | Chưa chạy; phiên E2E dừng tại M10 / ENV-001 trước khi mở UI. | NOT_TESTED | N/A | N/A |
| B-02 | Hướng dẫn PIT | MASONRY 4 | BM-01 | KT phụ trách, bản vẽ hoặc hồ sơ cải tạo | Ghi hướng dẫn, chứng cứ và xác nhận đã hiểu | Chưa chạy; phiên E2E dừng tại M10 / ENV-001 trước khi mở UI. | NOT_TESTED | N/A | N/A |
| B-03 | L1, kiểm tra PIT | MASONRY 4 | BM-02 | Có lịch, bê tông đủ 72 giờ để chốt | Đủ A–D/H, chéo, địa chỉ, ảnh và cảnh báo, hố méo đã xử lý | Chưa chạy; phiên E2E dừng tại M10 / ENV-001 trước khi mở UI. | NOT_TESTED | N/A | N/A |
| B-04 | L2 và lượt giữa | MASONRY 4 | BM-03 | Đến tầng theo nhánh | Đủ mọi tầng và cảnh báo của từng lượt T2 | Chưa chạy; phiên E2E dừng tại M10 / ENV-001 trước khi mở UI. | NOT_TESTED | N/A | N/A |
| B-05 | L3, OH | MASONRY 4 | BM-04 | Đến tầng trên cùng | Chốt OH, đường điện 3P, đo dọc hố và báo cáo | Chưa chạy; phiên E2E dừng tại M10 / ENV-001 trước khi mở UI. | NOT_TESTED | N/A | N/A |
| B-06 | L4, đặt sản xuất | MASONRY 4 | BM-05 | Xong tum, tiếp cận được PIT–tum | TP duyệt, đủ 40% gồm cọc, có đề nghị và đơn | Chưa chạy; phiên E2E dừng tại M10 / ENV-001 trước khi mở UI. | NOT_TESTED | N/A | N/A |
| B-07 | Rà soát trước hàng | MASONRY 4 | BM-07 | Có dự kiến ngày về | Đủ phần TRƯỚC tương ứng, tách khung với thang | Chưa chạy; phiên E2E dừng tại M10 / ENV-001 trước khi mở UI. | NOT_TESTED | N/A | N/A |
| B-08 | Kiểm tra bỏ bước khung | MASONRY 4 | N/A | Hố gạch qua 7 | Sang 9, không bắt lắp khung | Chưa chạy; phiên E2E dừng tại M10 / ENV-001 trước khi mở UI. | NOT_TESTED | N/A | N/A |
| B-09 | Cơ khí | MASONRY 4 | BM-07 | Thang đã về, đủ 3P | Đủ 90%, cơ khí tới UD | Chưa chạy; phiên E2E dừng tại M10 / ENV-001 trước khi mở UI. | NOT_TESTED | N/A | N/A |
| B-10 | Điện lần đầu | MASONRY 4 | BM-09.1 | Cơ khí sẵn sàng | Chạy tay, báo lại cơ khí | Chưa chạy; phiên E2E dừng tại M10 / ENV-001 trước khi mở UI. | NOT_TESTED | N/A | N/A |
| B-11 | Hoàn thiện cơ khí | MASONRY 4 | BM-07 | UD đạt | Hoàn tất, kiểm inox và ảnh | Chưa chạy; phiên E2E dừng tại M10 / ENV-001 trước khi mở UI. | NOT_TESTED | N/A | N/A |
| B-12 | Ốp đá hoặc gạch | MASONRY 4 | BM-07, BM-10 | Hoàn tất cơ khí | Đúng nhánh sill, đã ốp và khoan, không yêu cầu kính | Chưa chạy; phiên E2E dừng tại M10 / ENV-001 trước khi mở UI. | NOT_TESTED | N/A | N/A |
| B-13 | Hoàn thiện điện | MASONRY 4 | BM-09.2 | Mặt ngoài hoàn thành | Chạy tự động, cửa và thiết bị an toàn đủ | Chưa chạy; phiên E2E dừng tại M10 / ENV-001 trước khi mở UI. | NOT_TESTED | N/A | N/A |
| B-14 | Kiểm định và bàn giao | MASONRY 4 | BM-09.3–4 | Điện xong, có lịch | Kiểm định đạt sau thử lại, Sale bàn giao, thu đủ 100% | Chưa chạy; phiên E2E dừng tại M10 / ENV-001 trước khi mở UI. | NOT_TESTED | N/A | N/A |
| B-15 | Chuyển bảo trì | MASONRY 4 | Hồ sơ tiếp nhận | Đã kiểm định và thu đủ | Bảo trì nhận, Vật tư đóng bước | Chưa chạy; phiên E2E dừng tại M10 / ENV-001 trước khi mở UI. | NOT_TESTED | N/A | N/A |
| B-16 | Thực hiện dịch vụ | MASONRY 4 | BM-11, BM-10 | Mẫu được duyệt, đã đến hạn, check-in hợp lệ | Phiếu hoàn tất, hai chữ ký, năm nhóm ảnh, sinh lịch tiếp | Chưa chạy; phiên E2E dừng tại M10 / ENV-001 trước khi mở UI. | NOT_TESTED | N/A | N/A |

## 5. Danh sách lỗi phát hiện

| Issue ID | Test ID | Severity | Blocking | Layer | Mô tả lỗi | Phạm vi ảnh hưởng | Evidence | Trạng thái |
|---|---|---|---|---|---|---|---|---|
| QA-001 | M07 | P1 | NO | PostgreSQL quyền notification trigger | App role ban đầu thiếu quyền Push cần thiết; migration sau role creation đã cấp đủ và regression caller-role đã qua | M07 technical pass; assignment UI còn chưa xác minh | ~/.local/state/metalift/qa/QA-20261228-232823/fix/qa-regression.md | RESOLVED |
| ENV-001 | M10 | P1 | YES | Worker-to-host Ollama network | Worker không kết nối được Ollama endpoint cấu hình; host Ollama chỉ xác nhận lắng nghe loopback | M10 và G01–G14, X18 bị chặn; E2E dừng tại đây | ~/.local/state/metalift/qa/QA-20261228-232823/fix/qa-regression.md | OPEN |

### QA-001 — App role thiếu quyền cho notification trigger

| Thuộc tính | Nội dung |
| --- | --- |
| Test ID | M07 |
| BD Reference | BD A và C; luồng thông báo liên quan |
| Severity | P1 |
| Blocking | NO sau khi sửa quyền trên QA |
| Environment | QA cục bộ: database metalift |
| Role | PostgreSQL role metalift_app |
| Feature | Quyền DB cho notification trigger |
| Root cause | Android Push migration chạy trước khi metalift_app được tạo; conditional role grant không áp dụng. Compose không có migration cấp quyền Push sau init role. |
| Fix | Thêm migration idempotent 20270106_push_app_permissions.sql sau 014_app_role.sh và mount Android Push schema migration trước role setup. |
| Actual behavior after fix | Cả 9 quyền table/sequence cần thiết đều true. Caller role tạo được thông báo cho ADMIN, SALE, TECHNICIAN, CUSTOMER; trigger enqueue đúng một outbox record cho thiết bị active và bỏ qua tài khoản không có thiết bị/thiết bị inactive. |
| UI assignment acceptance | Chưa chạy thao tác gán Lead qua UI; không suy diễn thành đã xác minh. |
| Regression result | GLASS-6, MASONRY-4 và trigger Push regression PASSED (3 passed). |
| Evidence | ~/.local/state/metalift/qa/QA-20261228-232823/fix/qa-regression.md |
| Status | RESOLVED trên QA local; chưa deploy dev3/production. |

### ENV-001 — Worker không tới được Ollama QA

| Thuộc tính | Nội dung |
| --- | --- |
| Test ID | M10 |
| BD Reference | §8.8 |
| Severity | P1 |
| Blocking | YES |
| Environment | QA local worker và host Ollama |
| Actual behavior | Worker gọi http://host.docker.internal:11434/api/tags nhưng nhận URLError. Ollama host active trên 127.0.0.1:11434 và model qwen2.5:1.5b hiện diện qua localhost. |
| Confirmed root cause | Chưa khoanh vùng sâu hơn giữa route/bind/reachability; không thay đổi bind hoặc cấu hình host trong lượt này. |
| Impact | M10 BLOCKED; G01–G14 và X18 BLOCKED. Theo quy tắc dừng toàn cục, các ca còn lại không được chạy. |
| Re-test criteria | Cung cấp endpoint Ollama QA mà worker truy cập được trên đường mạng giới hạn cho QA; từ worker xác minh /api/tags và model trước khi tiếp tục G01–G14, X18. |
| Evidence | ~/.local/state/metalift/qa/QA-20261228-232823/fix/qa-regression.md |
| Status | OPEN |

## 6. Công việc cần hoàn tất để tiếp tục

| Action ID | Test ID | Công việc | Lý do | Blocking | Hướng dẫn | Điều kiện tiếp tục |
| --- | --- | --- | --- | --- | --- | --- |
| OPS-01 | M10 | Cấp endpoint Ollama dành cho QA có thể truy cập từ worker | GET /api/tags từ worker hiện trả URLError; host chỉ được xác nhận lắng nghe loopback | YES | Dùng endpoint QA riêng hoặc route giới hạn cho QA; giữ nguyên cấu hình host hiện tại cho tới khi có route an toàn | Worker truy cập /api/tags thành công và model qwen2.5:1.5b có trong response |
| OPS-02 | M11 | Cấu hình Firebase QA service account và đối chiếu project với Android QA client | FCM_SERVICE_ACCOUNT_JSON hiện vắng mặt; chưa có bằng chứng project mapping | YES cho M11/FCM | Đưa credential vào secret/env QA ngoài repo, xác nhận project ID khớp client trước mọi gửi thử | M11 xác nhận cấu hình QA riêng; không gửi tới thiết bị/người dùng thật |
| DEV-01 | M12–M15 | Kết nối điện thoại Android QA thật qua USB, mở khóa và chấp nhận RSA nếu được hỏi | ADB và Flutter không liệt kê Android | YES cho kiểm thử thiết bị | Kết nối thiết bị QA được phép vào máy chạy test; xác nhận thiết bị bằng adb devices -l | Thiết bị hiện trạng thái device; sau đó tiếp tục APK QA và M12–M15 |

## 7. Các chức năng bị chặn và chưa chạy

| Test ID | Chức năng | Status | Blocked By / lý do | Điều kiện để tiếp tục |
| --- | --- | --- | --- | --- |
| M10, G01–G14, X18 | Ollama reachability, các ca AI và hiệu suất phụ thuộc | BLOCKED | ENV-001: worker không kết nối Ollama endpoint | Mở endpoint QA có giới hạn; xác minh model từ worker |
| 438 ca trước đây phụ thuộc QA-001 | Các luồng chăm sóc, hợp đồng, dự án, kỹ thuật, lịch và xuyên vai trò | NOT_TESTED | QA-001 đã sửa kỹ thuật; chưa chạy tiếp vì phiên dừng tại M10 | Tiếp tục theo dependency graph sau khi M10 đạt |
| A-01–A-16, B-01–B-16 | Hai chuỗi QT-KT-01 | NOT_TESTED | Phiên dừng tại M10 trước khi mở UI nghiệp vụ; QT-KT-01 vẫn là bản dự thảo | Tiếp tục E2E sau khi blocker M10 được xử lý và prerequisite nghiệp vụ sẵn sàng |
| M12–M15 | Android thật và APK QA | NOT_TESTED | Không có thiết bị Android kết nối | Kết nối thiết bị QA thật rồi chạy lại |
| Các Test ID còn lại | Các ca độc lập hoặc phụ thuộc khác trong mục 3 | NOT_TESTED | Dừng phiên tại blocker đầu tiên M10 | Chạy tiếp sau M10 theo thứ tự plan |

## 8. Checkpoint khôi phục

| Thuộc tính | Nội dung |
| --- | --- |
| Last successful test case | M09; M08 còn IN_PROGRESS |
| Failed/blocked test case | M10 BLOCKED bởi ENV-001 |
| Resolved issue | QA-001; M07 technical PASSED trên QA local |
| Current account role | Không đăng nhập UI; không tạo nghiệp vụ trong QA chính |
| Current screen | N/A |
| Current business state | Không thực hiện gán Lead qua UI |
| Server state | QA local API/PostgreSQL còn healthy; grant migration đã áp dụng; không restart app. Dev3 chỉ kiểm tra đọc và không thay đổi. |
| Device state | Không có Android trong adb devices -l; chưa cài APK hoặc tạo adb reverse |
| Evidence location | ~/.local/state/metalift/qa/QA-20261228-232823/fix/qa-regression.md |
| Resume from | Giải quyết ENV-001, xác minh M10 từ worker, sau đó chạy G01–G14/X18 và tiếp tục theo dependency graph; hoàn tất M11 trước test FCM. |
| Regression tests required | Giữ lại kết quả M07 (3 passed); bổ sung UI gán Lead A-GIAO/B-GIAO. Sau khi M10 đạt, chạy các ca liên quan AI; cần điện thoại thật trước M12. |
| Temporary runtime changes | Chỉ grant QA-001 trên QA local. Regression Compose DB riêng đã được xóa sau test; không có deployment dev3/production. |
| Run ID and source baseline | QA-20261228-232823; ec1d49c683091ae0b10f1f4069818e75fdb91eda. |

## 9. Nhật ký bằng chứng và chạy lại

| Ngày/giờ | Test ID | Lần | Issue ID | Kết quả thực tế | Evidence |
| --- | --- | --- | --- | --- | --- |
| 2026-12-29 00:15 +07:00 | QA-001/M07 | Re-test | QA-001 | Migration quyền đã áp dụng trên QA; cả 9 quyền true; QA /health/ready HTTP 200 | ~/.local/state/metalift/qa/QA-20261228-232823/fix/qa-regression.md |
| 2026-12-29 00:15 +07:00 | M07 regression | 1 | QA-001 | GLASS-6, MASONRY-4 và notification trigger regression: 3 passed in 13.37s | ~/.local/state/metalift/qa/QA-20261228-232823/fix/qa-regression.md |
| 2026-12-29 | Backend checks | 1 | N/A | Ruff, format, mypy passed; regular pytest 77 passed, 3 skipped | ~/.local/state/metalift/qa/QA-20261228-232823/fix/qa-regression.md |
| 2026-12-29 | M08 | 1 | N/A | Media volume read/write/remove passed for QA process; media URL remains unverified | ~/.local/state/metalift/qa/QA-20261228-232823/fix/qa-regression.md |
| 2026-12-29 | M09 | 1 | N/A | Worker active, restart_count 0; inspected logs and UTC clocks passed | ~/.local/state/metalift/qa/QA-20261228-232823/fix/qa-regression.md |
| 2026-12-29 | M10 | 1 | ENV-001 | Worker GET /api/tags returned URLError; stop E2E session here | ~/.local/state/metalift/qa/QA-20261228-232823/fix/qa-regression.md |
| 2026-12-29 | M11 | Partial | N/A | QA FCM secret absent; no send attempted | ~/.local/state/metalift/qa/QA-20261228-232823/fix/qa-regression.md |
| 2026-12-29 | M12–M15 | Preflight | N/A | No Android device listed; cases remain NOT_TESTED | ~/.local/state/metalift/qa/QA-20261228-232823/fix/qa-regression.md |

## 10. Kết luận

| Nội dung | Kết quả |
| --- | --- |
| Quyết định và căn cứ | **INSUFFICIENT_EVIDENCE / NOT_READY**. QA-001 đã sửa và regression M07 đạt; ENV-001 chặn M10, 500 Test ID còn NOT_TESTED và không có thiết bị Android. |
| Phạm vi đã đạt | M01–M03, M07 kỹ thuật và M09 PASSED; backend checks đạt. |
| Phần chưa đạt hoặc chưa xác minh | M04–M06 còn một phần; M08/M11 còn một phần; M10 BLOCKED; UI assignment, nghiệp vụ E2E, QT-KT-01, FCM delivery và Android M12–M15 chưa kiểm thử. |
| Lỗi và ảnh hưởng | QA-001 RESOLVED trên local QA. ENV-001 OPEN/P1: worker không tới được Ollama QA; G01–G14 và X18 BLOCKED. |
| Thao tác tiếp theo | Cấp Ollama QA endpoint reachable từ worker, cấu hình FCM QA riêng, kết nối Android QA thật; resume tại M10 theo dependency graph. |
| Giới hạn triển khai | Migration quyền chỉ áp dụng trên QA local; không có deploy hoặc DB write trên dev3/production. Không kết luận production ready từ unit/integration tests. |
