# Báo cáo kiểm thử chức năng Meta Lift theo BD

**Ngày kiểm thử:** 27-12-2026  
**Source:** `develop` · `a1e643a` · working tree ban đầu sạch  
**Tiêu chí nghiệp vụ:** ưu tiên `docs/bd/1.QT-KT-01_Quy-trinh-ky-thuat_V261226.md` theo lựa chọn của người yêu cầu. Tài liệu này ghi rõ bản dự thảo lần 2. Khác biệt với BD gốc được đánh dấu.  
**Phạm vi:** chỉ kiểm thử và ghi nhận. Không sửa source hoặc triển khai lên dev3.

## Tóm tắt

| Hạng mục | Kết quả |
|---|---|
| Backend Ruff, format, mypy, pytest local | COMPLETED — quality gate đạt; 2 test tích hợp bị skip nếu không cấu hình QA DB |
| Mobile analyze, unit/widget test | COMPLETED — analyze không lỗi, 41 test passed |
| APK QA | COMPLETED — build debug thành công, cài được trên Xiaomi Android 11, màn hình đăng nhập hiển thị |
| Backend QA tích hợp PostgreSQL | INCOMPLETE — FAILED ở bước gán Lead do trigger push dùng app role thiếu quyền đọc bảng `push_devices` |
| Luồng nghiệp vụ A–G và QT-KT-01 trên thiết bị | INCOMPLETE — BLOCKED; chưa đăng nhập được để chạy nghiệp vụ và blocker backend chặn bước tạo/gán Lead |
| AI, thông báo, FCM, deep link, lịch bằng clock QA | INCOMPLETE — NOT_TESTED end-to-end |
| Production | **NOT_READY** |

Stack kiểm thử mới `metalift-bd-qa` được dựng độc lập, gồm PostgreSQL và media volume riêng, schema hiện tại, migration Android push và migration QT-KT-01. Không thay đổi stack `metalift-qa` cũ hoặc dev3. Backend QA mở ở `127.0.0.1:8002`. APK dùng package `com.metalift.metalift_mobile.qa` và được build với API QA qua USB reverse.

QA stack còn chạy sau kiểm thử để giữ điều kiện tái hiện. Có các tài khoản Admin tổng hợp `qa-admin*` được tạo bằng CLI ứng dụng. Không có khách hàng hoặc công trình thật trong stack mới. Chuyển tiếp cổng USB tạm đã được gỡ.

## Lỗi đã tái hiện

### QA-001 — Trigger notification bị app role từ chối quyền trên `push_devices`

| Trường | Chi tiết |
|---|---|
| Mức độ | P1 — chặn luồng nghiệp vụ ghi dữ liệu khi thao tác sinh thông báo |
| Yêu cầu liên quan | BD A, C; QT-KT-01 bước 01 và các bước có phát thông báo |
| Điều kiện | QA database mới áp dụng migration push; request dùng role `metalift_app`; app role chưa đăng ký FCM device |
| Tái hiện | Chạy `METALIFT_QA_DB` và `METALIFT_QA_APP` trỏ vào QA stack mới, sau đó chạy `pytest tests/test_workflow_db.py` |
| Kết quả mong đợi | Gán Lead tạo notification, ghi audit và trả kết quả thành công, kể cả khi chưa có thiết bị FCM |
| Kết quả thực tế | `POST /api/v1/admin/leads/assignments` lỗi `psycopg.errors.InsufficientPrivilege`, phát sinh khi trigger `metalift.enqueue_push_for_notification()` chạy truy vấn `push_devices` |
| Bằng chứng | Test `test_signed_project[GLASS-6]` thất bại tại thao tác gán Lead; log nêu thiếu quyền SELECT trên `push_devices` |
| Ảnh hưởng | Không hoàn tất phân công Lead, không tạo được đường chạy UI xuyên vai trò từ A sang B/C. Những thao tác downstream phụ thuộc hồ sơ dự án chưa thể nghiệm thu. Đây cũng ngăn kiểm tra FCM từ app role. |
| Khắc phục cần kiểm tra | Sửa quyền thực thi trigger hoặc quyền truy cập bảng theo nguyên tắc an toàn, rồi chạy lại cả hai ca GLASS và MASONRY cùng luồng UI. Lượt này giữ nguyên lỗi theo yêu cầu. |

## Ma trận chức năng A–G

| ID | Chức năng | Vai trò | Trạng thái | Kết quả và giới hạn |
|---|---|---|---|---|
| A-01 | Tạo Lead từ dữ liệu nhân sự | Admin/nhân sự | INCOMPLETE — BLOCKED | Chưa thao tác UI; stack QA không có dữ liệu và nhánh gán Lead lỗi QA-001. |
| A-02 | Import Excel và xác thực từng dòng | Admin | INCOMPLETE — NOT_TESTED | Chưa chạy upload qua UI. |
| A-03 | Sale nhận đúng Lead, Sale khác bị giới hạn | Sale A/B | INCOMPLETE — BLOCKED | Phụ thuộc A-01 và tài khoản QA được tạo qua luồng Admin. |
| B-01 | Chăm sóc bằng chat và lưu lịch sử | Sale/Khách hàng | INCOMPLETE — BLOCKED | Chưa có hồ sơ Lead/dự án để đi qua UI. |
| B-02 | Đánh giá chất lượng chăm sóc, tiềm năng, cảm xúc và gợi ý AI | Sale/Admin | INCOMPLETE — NOT_TESTED | Unit test không xác minh kết quả AI dịch vụ thực hoặc nội dung theo hội thoại. |
| B-03 | Lịch chăm sóc và thông báo Sale | Sale | INCOMPLETE — NOT_TESTED | Chưa kiểm tra notification trên thiết bị hoặc scheduler thực. |
| B-04 | Ngày ký, xác nhận ký, ảnh và nhật ký hợp đồng | Sale/Admin | INCOMPLETE — BLOCKED | Chưa tạo Lead và hợp đồng qua UI. |
| C-01 | Tạo/liên kết tài khoản Customer, xác nhận địa chỉ, gửi bàn giao | Sale/Customer | INCOMPLETE — BLOCKED | Chưa thực hiện qua UI; phụ thuộc Lead/hợp đồng. |
| C-02 | Admin tiếp nhận yêu cầu và phân công ở cấp yêu cầu dự án | Admin | INCOMPLETE — NOT_TESTED | Luồng có trong API/source nhưng chưa được quan sát qua UI. |
| C-03 | TP KT phân công kỹ thuật cho công trình và kiểm tra điều kiện cọc | TP KT/Kế toán | INCOMPLETE — BLOCKED | Chưa tạo công trình ký hợp đồng và chưa kiểm tra qua UI. |
| C-04 | Kỹ thuật nhận công trình và lập lịch khảo sát | Kỹ thuật | INCOMPLETE — BLOCKED | Không có công trình QA hợp lệ. |
| C-05 | Sale/Customer xem thông tin, lịch và liên hệ Kỹ thuật | Sale/Customer/Kỹ thuật | INCOMPLETE — NOT_TESTED | Chat, liên hệ và quyền theo vai trò chưa được xác minh trên thiết bị. |
| D-01 | PIT, lịch khảo sát, đo đạc, hiện trạng, ảnh và đánh giá khách hàng | Kỹ thuật/Customer | INCOMPLETE — BLOCKED | Chưa chạy lượt khảo sát qua UI hoặc địa điểm test. |
| D-02 | Lượt L2, lượt giữa, L3/OH, báo cáo xây dựng | Kỹ thuật/Customer/Admin | INCOMPLETE — BLOCKED | Chưa có trạng thái dự án để chạy nhiều lượt và xác minh OH. |
| E-01 | Checklist lắp đặt, điều kiện thanh toán và chuyển mốc | Kỹ thuật/TP KT/Kế toán | INCOMPLETE — BLOCKED | Chưa chạy UI; test tích hợp backend bị chặn trước vòng đời công trình. |
| E-02 | Nhánh thang kính và thang hố gạch | Kỹ thuật | INCOMPLETE — BLOCKED | Cả hai nhánh tích hợp GLASS-6/MASONRY-4 chưa vượt qua thao tác gán Lead. |
| F-01 | Bàn giao Bảo trì, lập lịch và chu kỳ hai tháng | Vật tư/Bảo trì/Admin | INCOMPLETE — BLOCKED | Chưa chạy trên UI. |
| F-02 | Nhắc bảo trì, check-in GPS, BM-11, ảnh, chữ ký, lịch tiếp | Kỹ thuật/Customer | INCOMPLETE — NOT_TESTED | Chưa kiểm tra thông báo thực trên điện thoại hoặc hoàn tất dịch vụ qua UI. |
| G-01 | Dashboard, đánh giá Sale và cảnh báo Admin | Admin | INCOMPLETE — NOT_TESTED | Chưa xác minh dữ liệu vận hành thật trong QA. |
| G-02 | AI rà soát, thông báo/hỏi và chờ chỉ thị | Admin/AI | INCOMPLETE — NOT_TESTED | Chưa tạo được tình huống end-to-end; không khẳng định Ollama worker hoặc hành vi AI đạt. |
| X-01 | Gọi qua app và ghi âm | Sale/Customer | OUT_OF_SCOPE | Skill loại trừ tích hợp tổng đài riêng; chức năng gọi trong app theo BD/thiết kế chưa được nghiệm thu. |

## Ma trận QT-KT-01 và biểu mẫu

| Bước | Biểu mẫu | Trạng thái | Ghi nhận |
|---:|---|---|---|
| 01 | BM-01 | INCOMPLETE — BLOCKED | Chưa lập hồ sơ công trình; test dừng trước khi phân công Sale thành công. |
| 02 | BM-01/hướng dẫn PIT | INCOMPLETE — NOT_TESTED | Chưa xác minh nội dung hướng dẫn, xác nhận chủ nhà/XD hoặc bằng chứng. |
| 03 | BM-02 | INCOMPLETE — NOT_TESTED | Chưa kiểm tra mốc PIT ba ngày, kích thước, ảnh và khuyến cáo. |
| 04 | BM-03 | INCOMPLETE — NOT_TESTED | Chưa kiểm tra L2 và lượt giữa theo số tầng. |
| 05 | BM-04 | INCOMPLETE — NOT_TESTED | Chưa kiểm tra OH, điện 3P và số đo. |
| 06 | BM-05 | INCOMPLETE — NOT_TESTED | Chưa xác minh số đo, duyệt TP KT hoặc chặn sản xuất khi chưa đủ 40%. |
| 07 | BM-06, BM-07 | INCOMPLETE — NOT_TESTED | Chưa kiểm tra rà soát riêng khung và thang về. |
| 08 | BM-06 | INCOMPLETE — NOT_TESTED | Chưa chạy nhánh thang kính. |
| 09 | BM-07 | INCOMPLETE — NOT_TESTED | Chưa xác minh điều kiện điện 3P, đợt 50% và tiến độ UD. |
| 10 | BM-09 phần 1 | INCOMPLETE — NOT_TESTED | Chưa xác minh báo UD và đội điện. |
| 11 | BM-07 | INCOMPLETE — NOT_TESTED | Chưa kiểm tra ảnh nghiệm thu cơ khí. |
| 12 | BM-07, BM-08, BM-10 | INCOMPLETE — NOT_TESTED | Chưa kiểm tra phân nhánh gạch/đá, lắp kính và ghi phát sinh. |
| 13 | BM-09 phần 2 | INCOMPLETE — NOT_TESTED | Chưa xác minh chạy tự động và các mục an toàn. |
| 14 | BM-09 phần 3, 4 | INCOMPLETE — NOT_TESTED | Chưa xác minh kiểm định, bàn giao, thu 10% hoặc nhánh kiểm định lại. |
| 15 | Hồ sơ tiếp nhận Bảo trì | INCOMPLETE — NOT_TESTED | Chưa kiểm tra chức trách Vật tư và xác nhận Bảo trì. |
| 16 | BM-11 | INCOMPLETE — NOT_TESTED | Chưa kiểm tra chu kỳ, checklist, năm nhóm ảnh, chữ ký và ngày hẹn tiếp theo. |

## Kiểm tra đã chạy

| Kiểm tra | Kết quả |
|---|---|
| `ruff check` | Passed |
| `ruff format --check` | Passed, 391 file đã format |
| `mypy app` | Passed, 371 file nguồn |
| `pytest` backend local | 77 passed, 2 skipped; hai test tích hợp PostgreSQL được skip khi không đặt `METALIFT_QA_DB` |
| Backend QA, migrations | Server và PostgreSQL healthy; schema có `site_workflows`, `site_workflow_tasks`, `push_devices`; OpenAPI QA có 147 method/path |
| `flutter analyze` | Passed, không có lỗi |
| `flutter test` | Passed, 41 test |
| APK QA debug build | Passed; SHA-256 `c893f023f05f7088dead3faaf4146afddb2b9dbbc9285f0dd9989c7b3f76574f` |
| Điện thoại thật | Xiaomi 220333QPG, Android 11; APK QA cài và mở được, màn hình đăng nhập render; chưa xác minh login hoặc luồng nghiệp vụ xuyên app |
| FCM | Chưa cấu hình service account/client Firebase cho QA; không xác minh gửi push, notification shade hoặc deep link |
| Dev3 | Không triển khai; kiểm tra trước đó trong phiên cho thấy HTTP health qua mạng riêng 200, truy cập public timeout |

## Giới hạn và khác biệt nghiệp vụ

- QT-KT-01 là bản dự thảo. Các biểu mẫu, checklist chi tiết, chuẩn kỹ thuật, ngưỡng GPS, lịch sử phê duyệt và một số điều kiện nghiệm thu chưa có nguồn nghiệp vụ được duyệt. Báo cáo không suy diễn chúng thành chuẩn đã phê duyệt.
- QT-KT-01 giao TP KT phân công kỹ thuật ở cấp công trình sau khi xác nhận cọc. BD gốc mô tả Admin phân công kỹ thuật sau khi nhận yêu cầu dự án. Hai luồng được giữ riêng trong ma trận, chưa kiểm chứng hành vi giao diện.
- Health check QA không chứng minh khả năng vận hành toàn bộ nghiệp vụ. Unit/widget test và test source không thay thế test UI trên vai trò thực.
- Chưa có bằng chứng hoàn tất luồng chính trên build cuối hoặc dự án thứ hai. Không kết luận sẵn sàng phát hành.
- Stack QA độc lập còn chạy và chứa các tài khoản Admin synthetic; cần giữ để tái hiện QA-001 hoặc xóa bằng Compose khi quyết định dọn test environment.

## Kết luận

**Release: NOT_READY.** Lỗi quyền ở trigger notification làm thất bại thao tác gán Lead trên PostgreSQL QA. Toàn bộ luồng nghiệp vụ sau điểm này chưa được nghiệm thu end-to-end. Lượt này không thay đổi source, không sửa lỗi và không triển khai lên dev3.
