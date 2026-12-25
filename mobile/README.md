# Meta Lift Mobile

Ứng dụng Flutter nền tảng cho hệ thống vận hành thang máy **Meta Lift**.

## Kiến trúc thư mục (`lib/`)

- `app/` — Composition root, theme, `GoRouter` và cấu hình ứng dụng.
- `core/` — `Setting` gom `.env`, endpoint constants, màu sắc và chuỗi hiển thị; `ServiceApi` cung cấp HTTP RAW qua Dio; `AppDatabase` cung cấp CRUD SQLite tổng quát.
- `services/metalift_backend/` — mỗi endpoint đã triển khai trong backend một file service, gửi request và trả data RAW.
- `shared/` — Thành phần UI và tiện ích dùng chung giữa nhiều tính năng.
- `features/` — Các module nghiệp vụ; controller điều phối service/query, xử lý data và cung cấp state cho screen.

## Thiết lập môi trường

Ứng dụng tải `app.env` như asset trước khi khởi chạy. File chỉ nên chứa cấu hình công khai vì nội dung được đóng gói vào ứng dụng. Sao chép file mẫu để tạo cấu hình local:

```bash
cp .env.example app.env
flutter pub get
flutter run
```

Trên Android Emulator dùng `http://10.0.2.2:8000`. Trên iOS Simulator dùng `http://localhost:8000`.

Alias `metalift` lấy base URL từ `API_BASE_URL`, mặc định trong file mẫu `.env.example` là `https://metalift.s2w.click`. Các path endpoint được ghép theo API contract. Website Meta Lift cũng dùng cùng server URL qua cấu hình môi trường frontend.

SQLite lưu một cặp access/refresh token trong sandbox ứng dụng trên Android và iOS. Cặp token chỉ được ghi bền vững khi bật **Ghi nhớ đăng nhập**; Web chưa hỗ trợ lưu phiên bằng SQLite.

## Kiểm tra chất lượng

```bash
dart format --output=none --set-exit-if-changed .
flutter analyze
flutter test
```
