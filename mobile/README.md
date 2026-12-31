# Meta Lift Mobile

Ứng dụng Flutter nền tảng cho hệ thống vận hành thang máy **Meta Lift**.

## Kiến trúc thư mục (`lib/`)

- `app/` — Composition root, theme, `GoRouter` và cấu hình ứng dụng.
- `core/` — `Setting` gom `.env`, endpoint constants, màu sắc và chuỗi hiển thị; `ServiceApi` cung cấp HTTP RAW qua Dio; `AppDatabase` cung cấp CRUD SQLite tổng quát.
- `services/metalift_backend/` — mỗi endpoint đã triển khai trong backend một file service, gửi request và trả data RAW.
- `shared/` — Thành phần UI và tiện ích dùng chung giữa nhiều tính năng.
- `features/` — Các module nghiệp vụ; controller điều phối service/query, xử lý data và cung cấp state cho screen.

## Thiết lập môi trường

Ứng dụng tải `.env` như asset trước khi khởi chạy. File chỉ nên chứa cấu hình công khai vì nội dung được đóng gói vào ứng dụng. Sao chép file mẫu để tạo cấu hình local:

```bash
cp .env.example .env
flutter pub get
flutter run
```

Với bản debug/profile, ứng dụng mặc định cho phép chạy trực tiếp nếu `API_BASE_URL` trong `.env` là `https://metalift.s2w.click` (Dev3) hoặc loopback (`http://127.0.0.1:<port>`, `http://localhost:<port>`), đồng thời tự cô lập SQLite sang `metalift_test.db`. Nếu `.env` trỏ tới host khác, debug/profile bắt buộc truyền `--dart-define=METALIFT_QA_API_BASE_URL=...` để tránh gửi dữ liệu thử nghiệm nhầm môi trường. Build QA Android dùng package `.qa`:

```bash
flutter build apk --debug \
  --dart-define=METALIFT_QA_API_BASE_URL=https://metalift.s2w.click
```

Có thể dùng `http://127.0.0.1:<port>` hoặc `http://localhost:<port>` cho QA loopback. Release không truyền biến QA này.

Trên Android Emulator dùng `http://10.0.2.2:8000`. Trên iOS Simulator dùng `http://localhost:8000`.

Alias `metalift` lấy base URL từ `API_BASE_URL`. Debug/profile thay giá trị đó bằng endpoint QA đã xác thực trong `METALIFT_QA_API_BASE_URL`; các path endpoint được ghép theo API contract. Website Meta Lift cũng dùng cùng server URL qua cấu hình môi trường frontend.

### Android push

FCM cần Firebase Android app config ở thời điểm build. Truyền `METALIFT_FIREBASE_API_KEY`, `METALIFT_FIREBASE_APP_ID`, `METALIFT_FIREBASE_MESSAGING_SENDER_ID` và `METALIFT_FIREBASE_PROJECT_ID` bằng `--dart-define`; không ghi các giá trị này vào source. Backend worker cần `FCM_SERVICE_ACCOUNT_JSON` qua secret của môi trường chạy. Không đưa service-account JSON vào mobile, Git hoặc log. Khi thiếu client config, app vẫn khởi động nhưng không đăng ký FCM.

Ví dụ build APK với các giá trị Firebase được cấp cho app Android:

```bash
flutter build apk --release \
  --dart-define="METALIFT_FIREBASE_API_KEY=${METALIFT_FIREBASE_API_KEY:?set Firebase Android API key}" \
  --dart-define="METALIFT_FIREBASE_APP_ID=${METALIFT_FIREBASE_APP_ID:?set Firebase Android app ID}" \
  --dart-define="METALIFT_FIREBASE_MESSAGING_SENDER_ID=${METALIFT_FIREBASE_MESSAGING_SENDER_ID:?set Firebase sender ID}" \
  --dart-define="METALIFT_FIREBASE_PROJECT_ID=${METALIFT_FIREBASE_PROJECT_ID:?set Firebase project ID}"
```

Push cần migration `infra/migrations/20261231_android_push.sql` trước khi cấu hình worker gửi thật.

SQLite lưu một cặp access/refresh token trong sandbox ứng dụng trên Android và iOS. Cặp token chỉ được ghi bền vững khi bật **Ghi nhớ đăng nhập**; Web chưa hỗ trợ lưu phiên bằng SQLite.

## Kiểm tra chất lượng

```bash
dart format --output=none --set-exit-if-changed .
flutter analyze
flutter test
```
