# Điện thoại thật và thời gian

## Chuẩn bị thiết bị

Xác định Android/iOS và công cụ được phép. Android: `adb devices -l`, `scripts/device-check.sh SERIAL`; xác minh serial, model, OS, kích thước, thiết bị không phải emulator. Nếu nhiều thiết bị, không chọn ngẫu nhiên. Chỉ thao tác thiết bị test đã được người dùng cho phép. Với iOS, dùng công cụ phù hợp như XCUITest hoặc Appium đã cấu hình; không giả định có signing, driver hoặc quyền. Không bỏ qua hộp thoại cấp quyền hệ điều hành; chấp nhận quyền cần thiết trong phạm vi được phép, nếu cần con người thì ghi HUMAN_REQUIRED.

Dò package/bundle ID, flavor và entrypoint từ dự án, không hardcode. Xác minh build trỏ staging trước khi nhập liệu; không cài bản có endpoint production nhầm. Ưu tiên accessibility/semantics/resource ID rồi mới tọa độ theo ảnh hiện tại. Dùng Appium/UIAutomator nếu sẵn có; ADB input là phương án dự phòng. UI dump có thể không thấy widget Flutter: dùng ảnh và kiểm tra semantics, bổ sung semantics đúng chuẩn nếu cần; không ép debug bypass. Tiếng Việt: ưu tiên Appium/IME được phép hoặc nhập bằng công cụ UI hỗ trợ Unicode; không giả định `adb input text` hỗ trợ mọi ký tự.

Ví dụ Android (thay SERIAL, X/Y, PACKAGE theo phát hiện thật):

```sh
adb -s SERIAL shell input tap X Y
adb -s SERIAL shell input swipe X1 Y1 X2 Y2 350
adb -s SERIAL shell input keyevent KEYCODE_BACK
adb -s SERIAL shell am start -a android.settings.DATE_SETTINGS
adb -s SERIAL shell uiautomator dump /sdcard/metalift-ui.xml
adb -s SERIAL pull /sdcard/metalift-ui.xml /tmp/metalift-ui.xml
adb -s SERIAL logcat -d -t 500
```

Sau thao tác quan trọng, chờ UI ổn định theo điều kiện (có timeout), quan sát screenshot/UI, không gửi chuỗi tap mù hoặc mặc nhiên xem HTTP 200 là thành công. `scripts/capture-screen.sh SERIAL OUT.png` lưu bằng chứng cục bộ khi cần chẩn đoán; không cần tập hợp thành báo cáo. Giữ ảnh/log ngoài git, không chia sẻ PII, token, mật khẩu, OTP. Để test file picker, có thể chuyển fixture Excel vào thư mục test trên thiết bị rồi chọn qua UI. Không upload ảnh riêng tư. Camera thật, vị trí thực địa, quyền vật lý không thể tự thực hiện thì ghi rõ giới hạn.

## Quyết định nguồn thời gian

1. Đọc cách tạo lịch, timezone, clock phía client/server, local notification, push, scheduler/worker, DB timestamps, token expiry. Xác định ngày giờ theo timezone nghiệp vụ (ví dụ Asia/Ho_Chi_Minh nếu repo quy định; không ép timezone khác). Lưu thời gian, timezone, auto time/auto zone ban đầu, trạng thái scheduler và phiên đăng nhập. Chọn lịch test ngắn nhất hợp lệ qua UI.
2. Nếu logic lịch/nhắc ở client và thiết bị test cho phép, mở Settings ngày giờ, tắt auto time nếu cần, chỉnh ngày đến mốc test qua UI; kiểm tra đồng hồ sau thay đổi. Nếu không chỉnh được bằng UI, chỉ sử dụng phương pháp OS hợp lệ khác; không root, không vượt khóa. Nếu đổi giờ ảnh hưởng TLS/token/dịch vụ, ưu tiên test clock cô lập và giữ giờ thiết bị chính xác. Không điều chỉnh đồng hồ máy người dùng hoặc server dùng chung.
3. Nếu logic ở Backend: ưu tiên clock injectable có phạm vi staging/test tenant và scheduler thật. Nếu đã có test clock, dùng cơ chế đó. Nếu chưa có, chỉ thêm abstraction tối thiểu có guard ngoài production, kiểm tra timezone/time boundary và dùng cùng logic nghiệp vụ thật. Không sửa cột thời gian bằng SQL để đi tắt. Không hardcode giờ, không mở endpoint debug không auth; bản release phải không thể kích hoạt clock test. Tránh đổi giờ toàn máy chủ kể cả staging nếu dùng chung. Chỉ kích hoạt scheduler chính thức trong môi trường test nếu cần để tăng tốc; chạy thủ công chứng minh logic job nhưng chưa chứng minh trigger tự động, cần xác minh thêm cấu hình và ít nhất một chu kỳ tự động thực sự, hoặc ghi INCOMPLETE.
4. Với push thực, giữ kênh test và device token hợp lệ, không mock kết quả hiển thị; kiểm tra scheduler tạo job → delivery → OS notification → tap deep link. Với local notification, kiểm tra cơ chế OS theo quyền. Nếu clock giả chỉ chứng minh logic mà không kiểm tra được delivery thực, không đánh dấu chức năng thông báo hoàn thiện.

## Kịch bản chuẩn cho lịch ngày T

- Engineer/Sale tạo lịch qua UI ở trước T−3 đủ thời gian theo đặc tả; nhận ID, ngày, người nhận và trạng thái từ màn hình.
- Dịch tới từng mốc liên tiếp theo đúng nguồn clock: T−3, T−2, T−1, T (và trước ngưỡng đầu tiên nếu khả thi). Không nhảy qua tất cả ngày rồi tự kết luận đã nhận đủ. Kiểm tra ngày/giờ cụ thể theo rules; BD chỉ nói nhắc 3 ngày, giờ cụ thể cần đối chiếu.
- Ở mỗi mốc, đăng nhập đúng tài khoản nhận trước khi kiểm tra, cho scheduler chạy qua đường thực, mở notification shade/inbox phù hợp, kiểm tra nội dung/đối tượng/mốc; bấm thông báo kiểm tra đúng hồ sơ. Kiểm tra không nhận ở tài khoản khác nếu quy định.
- Kiểm tra duplicate khi scheduler retry; đổi/hủy lịch nếu đặc tả, xác minh không còn thông báo cũ; foreground, background, lock screen và đóng app bình thường theo OS. Không nhầm force-stop với background.
- Tại ngày T, thao tác thực hiện nghiệp vụ qua UI; xác minh bên nhận, tạo lịch tiếp theo. Dùng cùng dữ liệu dự án, duy trì clock tiến về trước trong luồng. Nếu cần reset clock cho case độc lập, dùng fixture riêng.
- Với xác minh GPS, ưu tiên vị trí thực tại địa điểm test được phép. Mock location chỉ dùng thiết bị test có quyền, ghi rõ phạm vi; không trình bày như đã xác minh tại công trình thật.

## Khôi phục bắt buộc

Ngay cả nếu bị lỗi, khôi phục auto-time/timezone và ngày giờ chính xác, quyền/cấu hình mạng/notification đã thay đổi (trừ thay đổi người dùng yêu cầu giữ), mock location, clock test, scheduler và các cấu hình tạm. Xác minh app kết nối lại, không có job test tồn đọng gây gửi thật. Duy trì checkpoint để khôi phục nếu phiên bị gián đoạn. Không tự xóa dữ liệu ngoài phạm vi fixture được phép. Nếu không thể khôi phục, nêu rõ trong kết quả ngắn; đó là blocker.
