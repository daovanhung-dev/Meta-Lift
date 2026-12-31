# Meta Lift | Tình trạng chức năng theo QT-KT-01

Cập nhật: 26-12-2026
Phạm vi đối chiếu: [QT-KT-01 bản dự thảo lần 2](../bd/1.QT-KT-01_Quy-trinh-ky-thuat_V261226.md), từ tiếp nhận công trình đến bảo trì.

## Kết luận

Đã triển khai logic cho 16 bước QT-KT-01, biểu mẫu BM-01 đến BM-11, nhật ký phát sinh BM-10, phân quyền theo chức trách, hồ sơ bằng chứng và giao việc nội bộ. Backend và mobile đã được kiểm tra local; backend mới đã được deploy lên dev3.

**Chưa nghiệm thu xuyên suốt trên công trình thật.** Theo yêu cầu, dev3 hiện chỉ còn tài khoản `admin`; dữ liệu công trình giả, các tài khoản vai trò khác, biểu mẫu đã lưu, phân công và media đã bị xóa. APK QA đã cài và mở trên Android 11, màn hình đăng nhập hiển thị; chưa thể chạy các bước vai trò vì môi trường chỉ còn Admin. Tài liệu nghiệp vụ cũng tự ghi trạng thái dự thảo lần 2.

## Tình trạng 16 bước

| Bước | Luồng đã triển khai |
|---|---|
| 01 · Tiếp nhận và phân công | Gắn workflow theo công trình, yêu cầu hợp đồng và khoản cọc đã xác nhận, lưu KT phụ trách và lịch sử thay đổi. BM-01 cho phép bổ sung thông tin còn thiếu. |
| 02 · Hướng dẫn làm pit | Lưu hướng dẫn, thời điểm, xác nhận của chủ nhà/XD và bằng chứng gửi. Nhà cải tạo có thể ghi nhận khảo sát hiện trạng, nhận xét và ảnh/tài liệu tại công trình khi không có đủ bản vẽ. |
| 03 · L1 kiểm tra pit | BM-02 kiểm tra thời gian sau khi đổ pit, kích thước, số đo dọc hố, checklist, khuyến cáo và bằng chứng. |
| 04 · L2 và lượt giữa | Lập lịch lượt theo số tầng; mỗi lượt kiểm tra đủ A/B/C/D/H cho mọi tầng đã xây, kèm ảnh và thông báo khách hàng. |
| 05 · L3 kiểm tra OH | BM-04 kiểm tra OH, móc treo, ô thoáng, điện 3P và số đo cho từng tầng đã xây. |
| 06 · L4 chốt sản xuất | BM-05 yêu cầu đủ số đo từ tum đến pit và trị số nhỏ nhất; TP KT duyệt. Chỉ cho đặt sản xuất sau khi hợp đồng có giá trị và đã xác nhận đủ 40%. Giao việc gửi yêu cầu thanh toán và đơn sản xuất được ghi nhận nội bộ. |
| 07 · Rà soát hàng về | Tách điều kiện BM-06 trước khi khung về và BM-07 trước khi thang về; hai lần giao hàng có thể được ghi riêng. |
| 08 · Lắp khung | Ghi nhận khung về, lắp, bọc và kiểm tra khe hở. Phần hoàn thiện của chủ nhà được theo dõi tiếp ở bước 12; không bắt hoàn thành sớm. |
| 09 · Lắp cơ khí | Kiểm tra thang đã về, BM-07, điện 3P và checklist cơ khí đến mức chạy UD; yêu cầu đã gửi đề nghị 50% và đã xác nhận đủ 90% lũy kế. |
| 10 · Điện lần 1, chạy UD | BM-09 ghi điều kiện chạy bằng nút tay trước khi sang hoàn thiện cơ khí. |
| 11 · Cơ khí hoàn thiện | BM-07 ghi kết quả cơ khí, inox cửa tầng và bộ ảnh nghiệm thu. |
| 12 · Ốp đá/gạch, lắp kính | Phân biệt đá với gạch để chỉ yêu cầu dán bảo vệ sill khi ốp gạch. Luồng kính kiểm tra phần việc còn lại của chủ nhà, BM-06/BM-07, BM-08, thời điểm kính về và ghi lỗi vào BM-10. |
| 13 · Điện hoàn thiện | BM-09 kiểm tra thang chạy tự động ổn định trước bước kiểm định. |
| 14 · Kiểm định, bàn giao | Ghi kết quả kiểm định, điều kiện thu đủ 100%, cho Sale cập nhật phần bàn giao BM-09 và đính kèm bằng chứng bàn giao. |
| 15 · Chuyển bảo trì | Yêu cầu đúng chức trách Vật tư và xác nhận tiếp nhận của Bảo trì trước khi lập kế hoạch. |
| 16 · Bảo trì | Chu kỳ hai tháng theo lịch, check-in, mẫu BM-11 được duyệt, checklist theo loại thang, năm nhóm ảnh, chữ ký hai bên, lý do đổi lịch và lịch tiếp theo. |

## Kiểm soát xuyên suốt

- **BM-10:** TP KT phải ghi lý do khi quyết định trách nhiệm; hệ thống đối chiếu thông báo L1 đến OH, báo lượt còn thiếu và giữ lại toàn bộ liên kết bằng chứng của các lượt trong quyết định.
- **Zalo, thanh toán, đặt sản xuất:** hệ thống theo dõi giao việc nội bộ, người được giao, người xác nhận đã gửi, thời điểm, tham chiếu và bằng chứng. Việc gửi Zalo, đề nghị khách thanh toán và đặt sản xuất vẫn do nhân sự thực hiện bên ngoài app.
- **Quyền:** kỹ thuật phụ trách công trình, Sale, TP KT, Kế toán, Vật tư và Bảo trì được kiểm tra theo vai trò/chức trách; khách chỉ đọc tiến độ được chia sẻ.
- **Bảo trì cũ:** luồng dịch vụ dùng chu kỳ tháng lịch hai tháng, mẫu BM-11 hiệu lực, chữ ký và ảnh bắt buộc; đổi lịch phải có lý do và lưu lịch sử.

## Triển khai và dữ liệu dev3

- Migration `20270105_qt_kt_internal_tasks.sql` đã áp dụng; bảng giao việc được tạo và quyền truy cập cho app role đã cấp.
- Image backend đang chạy: `sha256:3367affb184fa9031d90c982a96f875497167cf88f1bcedbf6c4d67225136af9`. SHA-256 module workflow trong container khớp source: `1ca17e6fa26cb6b40053498bee74c24e0efbd48b4b46b1862403d0cb30baaa6b`.
- Sau deploy và dọn dữ liệu: server và PostgreSQL healthy; `/health/live` và `/health/ready` công khai trả HTTP 200. OpenAPI công khai có route tạo giao việc và xác nhận đã gửi.
- Theo phạm vi đã chốt, DB nghiệp vụ và volume media hoạt động đã được dọn sạch; chỉ còn một tài khoản `admin` vai trò `ADMIN`, đang hoạt động. Bản sao lưu trước khi dọn nằm tại `/home/dev3/backups/metalift/qt-kt-before-cleanup-20261226/`; custom dump đọc được bằng `pg_restore`, archive media có 3 mục. Thư mục backup quyền `0700`.

## Kiểm tra đã chạy

- Backend: `ruff check`, `ruff format --check`, `mypy app` đều đạt; `pytest`: **77 passed, 1 skipped**.
- Mobile: `flutter analyze` không có lỗi; `flutter test`: **41 passed**; APK debug build thành công tại `mobile/build/app/outputs/flutter-apk/app-debug.apk`.
- Thiết bị Android 11 `220333QPG`: cài APK QA, mở được màn hình đăng nhập và hot restart thành công; công cụ Flutter không ghi nhận runtime error. Chưa xác minh thao tác sau đăng nhập hoặc luồng nghiệp vụ trên bản cuối.
- Không có thay đổi giao diện web trong phạm vi này; không chạy Firefox.

## Phần chưa nghiệm thu

Do chỉ giữ tài khoản admin và xóa dữ liệu giả theo yêu cầu, dev3 không còn tài khoản Sale/Kỹ thuật/Vật tư/Bảo trì, chức trách, mẫu bảo trì hoặc công trình để chạy một ca thật xuyên suốt. Cần tạo hồ sơ và phân quyền vận hành thật trước khi nghiệm thu các đường thành công/từ chối ở từng vai trò. Việc cài APK cần được cho phép trên điện thoại rồi mới kiểm tra được thao tác thực tế.
