# Tự sửa lỗi và điều kiện phát hành

## Vòng lặp sửa lỗi

1. Phân biệt lỗi sản phẩm, test data, thiết bị, quyền hoặc dịch vụ. Ghi checkpoint nhỏ: yêu cầu BD, vai trò, ID hồ sơ test, thao tác, expected/actual, build, clock và lỗi; chụp ảnh/log khi hữu ích.
2. Tái hiện qua UI nếu có thể; tìm nguyên nhân gốc Mobile/Backend/DB/AI/Storage/Scheduler. Kiểm tra contract, validation, transaction, idempotency, role/project ownership, cache, timezone và lỗi async.
3. Sửa code tối thiểu theo kiến trúc và convention repo. Không ghi đè thay đổi user. Nếu thiếu chức năng có đặc tả rõ ràng, triển khai đầy đủ UI/API/DB/quyền/notification liên quan; không thêm nghiệp vụ dựa trên phỏng đoán. Migration phải tương thích, được kiểm tra trong môi trường test, không chạy destructive migration hay sửa production.
4. Chạy lint/static analysis, unit/integration test liên quan và thêm regression test cho lỗi khi hợp lý. Dùng lệnh dự án (Flutter: xác định pubspec, flavor và lệnh build từ repo; không tự chọn package hoặc endpoint). Backend: test/build theo stack phát hiện; deploy staging được phép, không restart dịch vụ production. Kiểm tra build/deploy thành công và version thật đã cài.
5. Đăng nhập đúng vai trò, trở lại hồ sơ đang làm; kiểm tra dữ liệu không mất. Tái hiện chính thao tác UI, kiểm tra bên nhận, side effects và hồi quy các chức năng bị ảnh hưởng. Nếu vẫn lỗi, tiếp tục phân tích; tránh lặp lại thao tác vô ích. Nếu có blocker không thể tự giải quyết, ghi trạng thái thật, làm các phần độc lập.
6. Sau lần sửa cuối, chạy lại dự án mới từ A đến F, G xuyên suốt, ca phân quyền và nhánh quan trọng. Kết quả cũ bị ảnh hưởng bởi thay đổi cần xác minh lại. Xác định đúng commit/diff/build cuối. Không reset dữ liệu toàn hệ thống hoặc sửa test để che lỗi.

## Release gate

Trước khi ghi PRODUCTION_READY, xác minh tối thiểu:

- Từng yêu cầu BD bắt buộc thuộc phạm vi release được thực thi và xác minh trên build cuối; 4 vai trò, chuyển giao xuyên suốt, ít nhất một dự án mới hoàn thành luồng chính; các ca cách ly tài khoản/dự án, lịch/notification, AI và nhánh nghiệp vụ bắt buộc đều đạt.
- Không còn lỗi critical/high, lỗi cản trở nghiệp vụ, dữ liệu bị mất/trùng ngoài quy tắc, lỗi authorization, hay chức năng bắt buộc chưa xác minh. Không có HUMAN_REQUIRED bắt buộc còn tồn tại. Ngoại lệ tổng đài phải được chấp nhận rõ cho phạm vi release; nếu là điều kiện bắt buộc thì vẫn NOT_READY.
- Build release theo cấu hình repo thành công; kiểm tra các môi trường/endpoint/secret injection, TLS, quyền tối thiểu, bảo vệ API và storage, migration/rollback, health check, cấu hình push/worker/scheduler, logging không lộ bí mật. Không có bypass test trong release; clock test được vô hiệu hóa/không khả dụng. Xác minh bản build cuối tương ứng source cuối; nếu signing hoặc cấu hình production bắt buộc chưa thể kiểm tra, ghi HUMAN_REQUIRED hoặc INCOMPLETE phù hợp.
- Không nhầm staging pass với production đã được deploy hay được bảo đảm không có lỗi. Phát hành chỉ khi có yêu cầu riêng và đủ quyền. Không deploy, push, commit, hoặc thay đổi hạ tầng production tự ý.

## Đầu ra duy nhất (tin nhắn ngắn)

Không tạo tài liệu báo cáo QA, test-plan, coverage file, video hay bộ evidence bắt buộc. Checkpoint và ảnh/log tạm chỉ để thực thi. Kết quả cuối cùng gom nhóm chức năng theo trạng thái, không đưa số % tùy ý. Nếu một phân hệ có vài mục chưa đạt, tách mục cụ thể; không đánh dấu cả phân hệ COMPLETED. Không yêu cầu người dùng tự sửa những lỗi code agent có thể sửa.

```text
COMPLETED
- <Chức năng đã xác minh trên bản cuối>

HUMAN_REQUIRED
- <Chức năng>: <thao tác/cấp quyền chính xác cần người dùng>; <điều kiện phát hành bị ảnh hưởng>

INCOMPLETE
- <Chức năng>: <lỗi hoặc blocker thật, nếu còn>

OUT_OF_SCOPE
- <Ngoại lệ được chấp thuận và ảnh hưởng nếu có>

Release: PRODUCTION_READY | READY_PENDING_HUMAN_ACTION | NOT_READY
```

Chỉ dùng READY_PENDING_HUMAN_ACTION khi các mục còn lại thực sự chỉ cần thao tác con người và không có lỗi/chức năng thiếu khác; vẫn chưa đủ điều kiện phát hành. Nếu chưa chạy test hoặc thiếu thiết bị, không đánh dấu hoàn thiện. Nếu không có mục ở một nhóm, ghi Không có hoặc bỏ nhóm. Nêu rõ việc khôi phục đồng hồ/cấu hình nếu có blocker. Kết quả phải ngắn, dễ hành động; không liệt kê log hay báo cáo dài.
